/// Every twiddle the app offers, in display order.
///
/// To add one, append it to the list for its category in the matching file
/// (`Keyboard.swift`, `Dock.swift`, …). A new category needs a case in `Category`,
/// a file with its list, and a line here.
enum Catalog {
    static let all: [Twiddle] = keyboard + pointer + appearance + dock + finder + windows + shell
}
