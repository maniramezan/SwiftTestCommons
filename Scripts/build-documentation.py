#!/usr/bin/env python3
"""Build all DocC archives and verify declared API coverage, curation, links, and Swift examples.

The archives are built for iOS, where a DocC warning fails the build. A second build for macOS
catches symbol links that work on iOS only.
"""

import json
import os
import re
import shutil
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MODULES = ("SwiftTestCommons", "SwiftTestCommonsXCUI", "SwiftTestCommonsUI")
# SwiftTestCommonsXCUI depends on SwiftTestCommons, so these schemes build all three archives.
SCHEMES = ("SwiftTestCommonsXCUI", "SwiftTestCommonsUI")

OUTPUT = ROOT / ".build" / "documentation"
PRODUCTS = OUTPUT / "Build" / "Products" / "Debug-iphonesimulator"
MACOS_OUTPUT = ROOT / ".build" / "documentation-macos"
MACOS_PRODUCTS = MACOS_OUTPUT / "Build" / "Products" / "Debug"

DOCC_FLAGS = "--analyze --experimental-documentation-coverage"
# The mangled names of the platform types that RenderableView and HostedView resolve to.
PLATFORM_TYPES = {"So6UIViewC": "So6NSViewC", "So8UIWindowC": "So8NSWindowC"}


def build(destination, output, flags):
    """Builds every archive into `output` and returns the log."""
    # An unchanged archive is not rebuilt, and would not repeat its warnings.
    for archive in (output / "Build" / "Products").glob("*/*.doccarchive"):
        shutil.rmtree(archive)
    output.mkdir(parents=True, exist_ok=True)
    log = output / "build.log"
    with log.open("w") as stream:
        for scheme in SCHEMES:
            result = subprocess.run([
                "xcodebuild",
                "-scheme", scheme,
                "-destination", destination,
                "-derivedDataPath", str(output),
                "docbuild",
                f"OTHER_DOCC_FLAGS={flags}",
            ], cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT)
            if result.returncode:
                break
    text = log.read_text()
    if result.returncode:
        print(text)
        raise SystemExit(f"DocC build for {destination} failed; log: {log}")
    print(f"Build log: {log}")
    return text


def build_all():
    """Builds the iOS and macOS archives side by side and returns the macOS log."""
    print("Building DocC archives for iOS and macOS…", flush=True)
    with ThreadPoolExecutor() as pool:
        ios = pool.submit(
            build, "generic/platform=iOS Simulator", OUTPUT, f"--warnings-as-errors {DOCC_FLAGS}")
        macos = pool.submit(build, "generic/platform=macOS", MACOS_OUTPUT, DOCC_FLAGS)
        ios.result()
        return macos.result()


def declared_symbols(output, module):
    """Returns the public symbols that `module` declares, by precise identifier."""
    symbols = {}
    for path in (output / "Build" / "Intermediates.noindex").rglob("*.symbols.json"):
        graph = json.loads(path.read_text())
        if graph["module"]["name"] != module:
            continue
        for symbol in graph["symbols"]:
            # Inherited protocol implementations and synthesized operators are not
            # declarations owned by this package. Extension containers are represented
            # by DocC's extended-type pages rather than their compiler identifiers.
            if not symbol.get("location") or symbol["kind"]["identifier"] == "swift.extension":
                continue
            if symbol["accessLevel"] in ("public", "open"):
                symbols[symbol["identifier"]["precise"]] = symbol
    if not symbols:
        raise SystemExit(f"No declared public symbols found for {module} in {output}")
    return symbols


def identifiers_by_path(symbols):
    paths = {}
    for identifier, symbol in symbols.items():
        paths.setdefault("/".join(symbol["pathComponents"]), set()).add(identifier)
    return paths


def check_coverage(module):
    symbols = declared_symbols(OUTPUT, module)
    archive = PRODUCTS / f"{module}.doccarchive"
    coverage = {
        entry["referencePath"]: entry
        for entry in json.loads((archive / "documentation-coverage.json").read_text())
    }
    pages = {}
    curated = set()
    for path in (archive / "data" / "documentation").rglob("*.json"):
        page = json.loads(path.read_text())
        # DocC lists every symbol somewhere: it groups the ones nobody curated by kind and marks
        # those sections as generated. Only a handwritten list under a heading counts.
        for section in page.get("topicSections", []):
            if section.get("title") and not section.get("generated"):
                curated.update(section["identifiers"])
        identifier = page.get("metadata", {}).get("externalID")
        if identifier:
            pages[identifier] = page

    errors = []
    for identifier, symbol in symbols.items():
        name = "/".join(symbol["pathComponents"])
        page = pages.get(identifier)
        if not symbol.get("docComment", {}).get("lines"):
            errors.append(f"{name}: missing source documentation")
        if not page:
            errors.append(f"{name}: missing rendered DocC page")
            continue
        url = page["identifier"]["url"]
        if not coverage[url]["hasAbstract"]:
            errors.append(f"{name}: missing summary")
        if url not in curated:
            errors.append(f"{name}: not listed under a heading in a Topics section")
        signature = symbol.get("functionSignature", {})
        expected_parameters = {
            parameter.get("internalName", parameter["name"])
            for parameter in signature.get("parameters", [])
        }
        documented_parameters = {
            parameter["name"]
            for section in page.get("primaryContentSections", [])
            if section["kind"] == "parameters"
            for parameter in section["parameters"]
        }
        if expected_parameters - documented_parameters:
            errors.append(f"{name}: incomplete parameter documentation")
        returns = "".join(fragment["spelling"] for fragment in signature.get("returns", []))
        kind = symbol["kind"]["identifier"]
        if kind in ("swift.func", "swift.method", "swift.type.method") and returns not in ("", "Void", "()"):
            if not any(
                content.get("anchor") == "return-value"
                for section in page.get("primaryContentSections", [])
                for content in section.get("content", [])
            ):
                errors.append(f"{name}: missing return-value documentation")
    if errors:
        raise SystemExit(f"{module} documentation gaps:\n" + "\n".join(errors))
    print(f"{module}: {len(symbols)}/{len(symbols)} declared public APIs documented and curated")
    print(f"Archive: {archive}")


def is_platform_difference(message, ios_paths, macos_paths):
    """Whether a macOS link warning only reflects API that differs between the platforms.

    Links to API that macOS does not have cannot resolve there. Neither can a link that picks an
    overload by hash when a parameter is a `UIView` on iOS and an `NSView` on macOS, because the
    hash covers the parameter types. Any other warning is a mistake in the link.
    """
    missing = re.match(r"'(?P<name>.+?)' doesn't exist at '(?P<parent>[^']+)'", message)
    if missing:
        name = re.sub(r"-[0-9a-z]{4,5}$", "", missing["name"])
        for path in ios_paths.keys() - macos_paths.keys():
            parent, _, last = path.rpartition("/")
            if last == name and (not parent or missing["parent"].endswith(f"/{parent}")):
                return True
        return False
    overload = re.match(r"'\w+' isn't a disambiguation for '(?P<name>.+?)' at '(?P<parent>[^']+)'", message)
    if overload:
        for path, identifiers in ios_paths.items():
            parent, _, last = path.rpartition("/")
            if last != overload["name"] or (parent and not overload["parent"].endswith(f"/{parent}")):
                continue
            translated = set()
            for identifier in identifiers:
                for uikit, appkit in PLATFORM_TYPES.items():
                    identifier = identifier.replace(uikit, appkit)
                translated.add(identifier)
            if translated != identifiers and translated == macos_paths.get(path):
                return True
    return False


def macos_warnings(log):
    """Returns the messages of each source location that the log warns about.

    Xcode prints each warning twice, with different endings, so links are counted by location.
    Parallel output can also cut a warning short and continue the line with another one, so every
    source path starts a new warning.
    """
    source = f"{ROOT}/Sources/"
    warnings = {}
    for line in log.replace(source, f"\n{source}").splitlines():
        match = re.match(rf"({re.escape(source)}\S+?): (?:warning|error): (.*)", line)
        if match:
            warnings.setdefault(match[1], set()).add(match[2])
    return warnings


def check_macos(log):
    ios_paths = {}
    macos_paths = {}
    for module in MODULES:
        ios_paths.update(identifiers_by_path(declared_symbols(OUTPUT, module)))
        macos_paths.update(identifiers_by_path(declared_symbols(MACOS_OUTPUT, module)))
        if not (MACOS_PRODUCTS / f"{module}.doccarchive").exists():
            raise SystemExit(f"No macOS archive was built for {module}")
    # The checks above read the iOS archives, so API that exists on macOS alone would escape them.
    errors = [f"{path}: declared on macOS only, where documentation is not checked"
              for path in sorted(macos_paths.keys() - ios_paths.keys())]
    expected = set()
    for location, messages in sorted(macos_warnings(log).items()):
        # One intact copy is enough: any other copy of an expected warning may be cut short.
        if any(is_platform_difference(message, ios_paths, macos_paths) for message in messages):
            expected.add(location)
        else:
            errors += [f"{location}: {message}" for message in sorted(messages)]
    if errors:
        raise SystemExit("macOS documentation problems:\n" + "\n".join(errors))
    print(f"macOS: links resolve, except {len(expected)} to API that differs from iOS")


def check_manifest(code):
    with tempfile.TemporaryDirectory() as directory:
        manifest = Path(directory) / "Package.swift"
        manifest.write_text(
            '// swift-tools-version: 6.2\nimport PackageDescription\n'
            'let package = Package(name: "ExampleApp",\n' + code + '\n)\n'
        )
        subprocess.run(["swift", "package", "dump-package"], cwd=directory,
                       stdout=subprocess.DEVNULL, check=True)


def swift_examples():
    """Yields a name and the code of every complete Swift example in the README and the guides."""
    documents = [ROOT / "README.md"]
    for module in MODULES:
        documents += sorted((ROOT / "Sources" / module / f"{module}.docc").rglob("*.md"))
    for document in documents:
        blocks = re.findall(r"```swift\n(.*?)\n```", document.read_text(), re.DOTALL)
        for number, code in enumerate(blocks, 1):
            if ".package(url:" in code:
                check_manifest(code)
            else:
                path = document.relative_to(ROOT).with_suffix("")
                yield f"{'-'.join(path.parts)}-{number}", code


def check_examples(samples, platform, target, products):
    sdk = Path(subprocess.check_output(
        ["xcrun", "--sdk", platform, "--show-sdk-path"], text=True
    ).strip())
    compiler = Path(subprocess.check_output(
        ["xcrun", "--find", "swiftc"], text=True
    ).strip())
    testing_plugin = compiler.parent.parent / "lib/swift/host/plugins/testing/libTestingMacros.dylib"
    examples = OUTPUT / "examples" / platform
    examples.mkdir(parents=True, exist_ok=True)

    def type_check(example):
        name, code = example
        source = examples / f"{name}.swift"
        source.write_text(code + "\n")
        return subprocess.run([
            "xcrun", "swiftc", "-typecheck", "-swift-version", "6",
            "-target", target, "-sdk", str(sdk),
            "-I", str(products),
            "-I", str(sdk.parents[1] / "usr" / "lib"),
            "-F", str(sdk.parents[1] / "Library" / "Frameworks"),
            "-load-plugin-library", str(testing_plugin),
            str(source),
        ], cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)

    if platform == "macosx":
        samples = [(name, code) for name, code in samples if "import SwiftTestCommonsXCUI" not in code]
    with ThreadPoolExecutor(max_workers=min(4, os.cpu_count() or 1)) as pool:
        results = list(pool.map(type_check, samples))
    if not results:
        raise SystemExit("No Swift examples found")
    for result in results:
        if result.stdout:
            print(result.stdout)
    failures = sum(1 for result in results if result.returncode)
    if failures:
        raise SystemExit(f"{failures} of {len(results)} Swift examples do not type-check")
    print(f"Type-checked {len(results)} Swift examples for {platform}")


if __name__ == "__main__":
    macos_log = build_all()
    for module in MODULES:
        check_coverage(module)
    check_macos(macos_log)
    samples = list(swift_examples())
    check_examples(samples, "iphonesimulator", "arm64-apple-ios18.0-simulator", PRODUCTS)
    check_examples(samples, "macosx", "arm64-apple-macosx15.0", MACOS_PRODUCTS)
