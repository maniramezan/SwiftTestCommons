#if XCUI_AUTOMATION
    /// The one element `isHittable` accepts, stopping at the second.
    enum SoleMatch<Element> {
        case none
        case one(Element)
        case several

        init(in elements: some Sequence<Element>, where isHittable: (Element) -> Bool) {
            var found: Element?
            for element in elements where isHittable(element) {
                guard found == nil else {
                    self = .several
                    return
                }
                found = element
            }
            self = found.map { .one($0) } ?? .none
        }
    }
#endif
