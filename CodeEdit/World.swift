/// Mutable dependency-injection override point for tests; swapped before the app starts.
nonisolated(unsafe) var currentWorld: World = .init()

// Inspired by: https://vimeo.com/291588126
struct World {
    var shellClient: ShellClient = .live()
}
