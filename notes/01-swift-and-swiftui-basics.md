# 01 - Swift and SwiftUI Basics

## What is Swift?

Swift is Apple's programming language. It's what you use to write apps for iPhone, iPad, Mac, Apple Watch, and Apple TV. Apple created it in 2014 to replace Objective-C (the old, uglier language). Swift is:

- **Type-safe** -- every variable has a declared type, so you catch bugs at compile time, not at runtime
- **Modern** -- has features like optionals, closures, generics, and protocol-oriented programming
- **Fast** -- compiled to machine code (not interpreted like Python or JavaScript)

If you know JavaScript or Python, Swift will feel familiar in many ways.

---

## Swift Syntax Crash Course

### Variables and Constants

```swift
var name = "Marcus"    // var = mutable (can change later)
let age = 25           // let = immutable (cannot change -- like const in JS)

name = "Marcus Jr."    // OK -- var can be reassigned
// age = 26            // ERROR -- let cannot be reassigned
```

**Why does this matter?** Swift encourages you to use `let` everywhere you can. If a value won't change, declare it with `let`. The compiler will warn you if you use `var` when you don't need to. This prevents accidental mutations (a huge source of bugs).

### Types

```swift
let message: String = "Hello"      // text
let count: Int = 42                // whole number
let temperature: Double = 98.6    // decimal number
let isRecording: Bool = true      // true or false
let timestamp: Date = Date()      // current date and time
```

Swift can **infer** types, so you don't always need to write them:

```swift
let message = "Hello"       // Swift knows this is a String
let count = 42              // Swift knows this is an Int
```

But sometimes being explicit makes code clearer, especially in function signatures.

### Optionals (THIS IS IMPORTANT)

This is the #1 concept that trips up Swift beginners. An **optional** is a variable that might have a value, or might be `nil` (Swift's version of `null`/`undefined`).

```swift
var transcription: String? = nil   // the ? makes it optional

// Later, after transcription completes:
transcription = "Today I had a great idea..."
```

**Why do optionals exist?** In JavaScript, any variable can be `null` or `undefined` and your app just crashes at runtime. Swift forces you to explicitly handle the "this might be empty" case at compile time. This eliminates an entire category of bugs.

**How to use an optional's value:**

```swift
// Method 1: if-let unwrapping (safest, most common)
if let text = transcription {
    print(text)  // only runs if transcription is not nil
} else {
    print("No transcription yet")
}

// Method 2: guard-let (exit early if nil)
guard let text = transcription else {
    print("No transcription yet")
    return  // must exit the current scope
}
print(text)  // safe to use here -- guaranteed not nil

// Method 3: nil coalescing (provide a default)
let text = transcription ?? "No transcription"

// Method 4: force unwrap (DANGEROUS -- crashes if nil)
let text = transcription!  // AVOID THIS unless you're 100% sure it's not nil
```

In our app, optionals show up everywhere. A journal entry might not have a transcription yet (it's being processed). The audio player might not have a current time (nothing is playing).

### Functions

```swift
// Basic function
func greet(name: String) -> String {
    return "Hello, \(name)!"
}

let greeting = greet(name: "Marcus")  // "Hello, Marcus!"
```

Key things to notice:
- **Parameter labels**: when you call `greet(name: "Marcus")`, the `name:` part is required. Swift uses named parameters so function calls read like English.
- **Return type**: `-> String` means this function returns a String.
- **String interpolation**: `\(name)` embeds a variable inside a string. Like template literals in JS (`` `${name}` ``).

**Functions with multiple parameters:**

```swift
func saveEntry(text: String, duration: TimeInterval, at date: Date) {
    // `at` is the external label (used when calling)
    // `date` is the internal name (used inside the function)
}

saveEntry(text: "My thought", duration: 30.5, at: Date())
```

The `at date: Date` syntax is unique to Swift. `at` is what callers see, `date` is what the function body uses. This makes call sites read naturally: "save entry with text, duration, at date."

### Closures (Anonymous Functions)

Closures are like arrow functions in JavaScript:

```swift
// JavaScript:  const add = (a, b) => a + b
// Swift:
let add = { (a: Int, b: Int) -> Int in
    return a + b
}

// Shorthand (when Swift can infer types):
let add: (Int, Int) -> Int = { $0 + $1 }
// $0 = first parameter, $1 = second parameter
```

Closures are everywhere in SwiftUI (every view body, button action, etc.) and in async callbacks.

### Structs vs Classes

```swift
// Struct -- value type (copied when assigned)
struct JournalEntryData {
    var text: String
    var date: Date
}

// Class -- reference type (shared when assigned)
class AudioRecorder {
    var isRecording = false
    func start() { /* ... */ }
    func stop() { /* ... */ }
}
```

**When to use which:**
- **Structs** for data containers (models, configs, simple values). SwiftUI views are structs.
- **Classes** for objects with identity and lifecycle (services, managers, things that need to be shared across views). Things marked with `@Observable` or `@Model` are classes.

### Enums (Enumerations)

```swift
enum RecordingState {
    case idle          // not doing anything
    case recording     // actively recording
    case transcribing  // converting audio to text
    case done          // finished
}

var state: RecordingState = .idle

switch state {
case .idle:
    print("Ready to record")
case .recording:
    print("Recording...")
case .transcribing:
    print("Processing...")
case .done:
    print("All done!")
}
```

Swift enums are powerful. You can attach data to cases, add methods, and conform to protocols. We use them to track the recording screen's state.

### Protocols (Like Interfaces in TypeScript)

```swift
protocol TranscriptionProvider {
    func transcribe(audioURL: URL) async throws -> String
}
```

A protocol defines a contract: "any type that conforms to this must implement these methods." This is how we'll make Apple Speech and Whisper interchangeable -- both conform to the same protocol.

### async/await (Concurrency)

```swift
func transcribeAudio(url: URL) async throws -> String {
    let recognizer = SFSpeechRecognizer()
    let request = SFSpeechURLRecognitionRequest(url: url)
    let result = try await recognizer.recognitionTask(with: request)
    return result.bestTranscription.formattedString
}
```

- `async` = this function does work that takes time (network call, file I/O, processing)
- `await` = pause here until the async work completes
- `throws` = this function might fail (caller must handle errors with try/catch)

This is identical to `async/await` in JavaScript. If you know JS async, you know Swift async.

---

## What is SwiftUI?

SwiftUI is Apple's **declarative UI framework**. Instead of telling the system *how* to build the UI step by step ("create a label, set its text, add it to the view, position it at x,y"), you *declare* what the UI should look like for a given state, and SwiftUI figures out the rest.

### The Fundamental Concept: Views are a Function of State

```
UI = f(State)
```

You define your state (variables), you describe what the UI looks like for that state, and SwiftUI automatically updates the screen whenever the state changes. You never manually update UI elements.

### Your First SwiftUI View

```swift
import SwiftUI

struct RecordingView: View {
    @State private var isRecording = false  // state variable

    var body: some View {  // describes the UI
        VStack {  // vertical stack of elements
            Text(isRecording ? "Recording..." : "Tap to Record")
                .font(.title)

            Button(action: {
                isRecording.toggle()  // flip true/false
            }) {
                Image(systemName: isRecording ? "stop.circle.fill" : "mic.circle.fill")
                    .font(.system(size: 80))
                    .foregroundColor(isRecording ? .red : .blue)
            }
        }
    }
}
```

Let's break down every line:

- `import SwiftUI` -- loads the SwiftUI framework
- `struct RecordingView: View` -- defines a view. All SwiftUI views are structs that conform to the `View` protocol
- `@State private var isRecording = false` -- a **state variable**. When this changes, SwiftUI re-renders the view. `@State` is the magic keyword
- `var body: some View` -- required property. Returns the view hierarchy. `some View` means "some type that conforms to View" (the compiler figures out the exact type)
- `VStack { }` -- vertical stack. Arranges children top to bottom. (There's also `HStack` for horizontal, `ZStack` for layered)
- `Text(...)` -- displays text on screen
- `.font(.title)` -- a **modifier**. Modifiers chain onto views to change appearance/behavior
- `Button(action:) { }` -- a tappable button. The `action` closure runs when tapped. The trailing closure defines what the button looks like
- `Image(systemName:)` -- an SF Symbol icon (Apple's built-in icon library with 5,000+ icons)
- `.foregroundColor(...)` -- sets the color. Uses a ternary to be red when recording, blue when not

### Property Wrappers (The @ Things)

SwiftUI uses property wrappers (the `@Something` annotations) to manage data flow. These are the main ones we'll use:

```swift
// @State -- local state owned by this view
// When it changes, the view re-renders
@State private var isRecording = false

// @Binding -- a reference to a @State from a parent view
// The child view can read AND write the parent's state
@Binding var isRecording: Bool

// @Observable -- marks a class as observable (iOS 17+)
// Any @State or SwiftUI view reading its properties will auto-update
@Observable
class AudioRecorder {
    var isRecording = false
    var currentTime: TimeInterval = 0
}

// @Environment -- reads values from the SwiftUI environment
// (shared system values like color scheme, model context, dismiss action)
@Environment(\.modelContext) private var modelContext

// @Query -- fetches SwiftData models and auto-updates when data changes
@Query(sort: \JournalEntry.createdAt, order: .reverse)
private var entries: [JournalEntry]
```

**How data flows in SwiftUI:**

```
Parent View (@State owns the data)
    │
    ├── Child View A (@Binding reads/writes parent's data)
    │
    └── Child View B (@Binding reads/writes parent's data)
```

Or with shared services:

```
@Observable AudioRecorder (shared service)
    │
    ├── RecordingView (reads isRecording, currentTime)
    │
    └── PlaybackView (reads isPlaying, currentTime)
```

### Layout System

SwiftUI uses stacks, spacers, and padding instead of CSS:

```swift
VStack(spacing: 16) {          // vertical, 16pt gaps
    HStack {                    // horizontal row
        Image(systemName: "calendar")
        Text("June 11, 2026")
        Spacer()                // pushes everything left, fills remaining space
        Text("2:30 PM")
    }

    Text("Today I had an amazing idea about...")
        .padding()              // adds space around the text
        .background(Color.gray.opacity(0.1))  // light gray background
        .cornerRadius(12)       // rounded corners
}
.padding()  // padding around the whole VStack
```

### Navigation

```swift
NavigationStack {
    List(entries) { entry in
        NavigationLink(value: entry) {
            EntryRowView(entry: entry)  // what shows in the list
        }
    }
    .navigationTitle("Journal")
    .navigationDestination(for: JournalEntry.self) { entry in
        JournalEntryView(entry: entry)  // where the link navigates to
    }
}
```

`NavigationStack` is SwiftUI's navigation system. `NavigationLink` creates tappable rows that push a new screen onto the stack (the standard iOS "slide from right" animation).

### Modifiers You'll See Constantly

```swift
Text("Hello")
    .font(.headline)                    // text size/weight
    .foregroundColor(.primary)          // text color
    .padding()                          // spacing around element
    .frame(maxWidth: .infinity)         // sizing
    .background(Color.blue)             // background color/view
    .cornerRadius(12)                   // rounded corners
    .shadow(radius: 4)                  // drop shadow
    .opacity(0.8)                       // transparency
    .animation(.easeInOut, value: x)    // animate changes to x
    .onAppear { /* runs when view appears */ }
    .onDisappear { /* runs when view disappears */ }
    .sheet(isPresented: $showSheet) { /* modal view */ }
    .alert("Error", isPresented: $showError) { /* alert dialog */ }
```

Modifiers are **chained** and **order matters**. `.padding().background(.blue)` adds padding then colors the background (blue extends to the padding). `.background(.blue).padding()` colors the background then adds padding (blue does not extend to the padding).

---

## Key Takeaways

1. Use `let` by default, `var` only when the value changes
2. Optionals (`?`) are Swift's way of handling "this might be nil" -- unwrap them safely
3. SwiftUI views are structs with a `body` property that describes the UI
4. `@State` makes a variable reactive -- changing it re-renders the view
5. Layout uses `VStack`, `HStack`, `ZStack`, `Spacer`, and `.padding()`
6. Modifiers chain onto views to change appearance and behavior
7. Everything is a function of state: change the state, the UI updates automatically
