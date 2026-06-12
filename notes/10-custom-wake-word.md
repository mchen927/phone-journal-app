# 10 - Custom Wake Word ("Hey ThoughtDrop" Instead of "Hey Siri")

## The Short Answer

**Can you replace "Hey Siri" with "Hey ThoughtDrop" on iOS?**

Not through Apple's official APIs. Apple does not allow apps to register custom wake words 
that work system-wide like "Hey Siri." Siri is baked into the OS at a level apps can't touch.

BUT -- there are three paths, ranging from easy to advanced:

---

## Option 1: Vocal Shortcuts (iOS 18+) -- EASIEST

iOS 18 introduced **Vocal Shortcuts**, a system accessibility feature that lets users map 
ANY custom spoken phrase to ANY Shortcut action.

**How it works:**

1. User goes to Settings > Accessibility > Vocal Shortcuts
2. Taps "Set Up Vocal Shortcuts"
3. Records a custom phrase (e.g., "Hey Journal" or "ThoughtDrop")
4. Maps it to our app's Siri Shortcut ("Record a Journal Entry")

Now when the user says "Hey Journal" (even without saying "Hey Siri" first), iOS 
recognizes it and triggers our recording shortcut.

**Pros:**
- Zero code needed from us -- it's a built-in iOS feature
- Works system-wide, even from the lock screen
- User chooses their own phrase (personalization!)
- Reliable -- Apple built it

**Cons:**
- User has to set it up manually (we can guide them with an onboarding tutorial)
- Requires iOS 18+ and Accessibility settings
- Only works while the phone is listening (screen on or "Hey Siri" enabled)

**This is our recommended approach for v1.** We just need a good onboarding screen 
that walks users through setting up their Vocal Shortcut.

---

## Option 2: Action Button (iPhone 15 Pro+) -- ZERO FRICTION HARDWARE

iPhones since the 15 Pro have an **Action Button** (the button on the left side that 
replaced the mute switch). Users can assign it to any Shortcut.

**Setup:**
1. Settings > Action Button
2. Select "Shortcut"
3. Choose our "Record a Journal Entry" shortcut

Now a long-press of the Action Button opens our app to the recording screen.
Not voice-activated, but it's a single physical button press -- even faster than speaking.

**Pros:**
- Physical hardware button -- works even in noisy environments
- One press, no voice needed
- Very reliable

**Cons:**
- Only on iPhone 15 Pro and newer
- User has to configure it manually
- Uses up their Action Button (they might want it for something else)

---

## Option 3: Custom Wake Word with On-Device ML -- ADVANCED

This is the full "build your own Hey Siri" approach. It's technically possible but complex.

**How it works:**

1. Train a small ML model to recognize a specific phrase (e.g., "Hey ThoughtDrop")
   - Services like Outspoken (outspoken.cloud) or Heed let you train a custom 
     wake word model in minutes
   - The model is tiny: 40KB-2MB ONNX file
   
2. The model runs on-device, continuously listening to the microphone
   - Uses ONNX Runtime for iOS
   - Processes audio in real-time, looking for the wake word pattern
   
3. When the wake word is detected:
   - The app activates the recording screen
   - User starts speaking their journal entry

**The technical architecture:**

```swift
import AVFoundation
// import onnxruntime

class WakeWordDetector {
    private var audioEngine: AVAudioEngine    // live mic access
    private var model: ORTSession             // ONNX ML model
    
    func startListening() {
        // Tap into the microphone audio stream
        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, time in
            // Feed audio to the wake word model
            let pcmData = self.extractPCM(from: buffer)
            let isWakeWord = self.runInference(pcmData)
            
            if isWakeWord {
                // Wake word detected! Start recording
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .startRecording, object: nil)
                }
            }
        }
        
        audioEngine.prepare()
        try? audioEngine.start()
    }
}
```

**Pros:**
- True custom wake word ("Hey ThoughtDrop", "Hey Journal", anything)
- Works without Siri
- On-device, private
- Cool differentiator -- no competitor does this

**Cons:**
- **Battery drain**: continuously listening to the microphone uses significant battery
  (this is why "Hey Siri" is implemented in hardware, not software)
- **Background limitations**: iOS aggressively kills background audio processing. 
  The app would need to be in the foreground or use background audio modes 
  (which Apple may reject in App Store review)
- **Complexity**: training models, ONNX integration, audio pipeline management
- **Accuracy**: custom models can have false positives (phantom activations) or 
  false negatives (not hearing you)
- **App Store risk**: Apple might reject an app that continuously listens to the mic

**Verdict:** This is a Phase 3 or Phase 4 feature. Cool for demos, but the battery 
and background limitations make it impractical as the primary activation method on iOS.

---

## Option 4: Back Tap (iPhone 8+) -- CLEVER HACK

iOS 14+ lets users double-tap or triple-tap the BACK of their phone to trigger 
a Shortcut. It's an accessibility feature that works surprisingly well.

**Setup:**
1. Settings > Accessibility > Touch > Back Tap
2. Double Tap → "Record a Journal Entry" shortcut

Now the user double-taps the back of their iPhone and the recording screen opens.

**Pros:**
- Works on all iPhones since iPhone 8
- Truly zero-friction (no voice, no finding buttons)
- Works silently (great for quiet environments like meetings or libraries)

**Cons:**
- Accidental triggers are common (walking, putting phone down)
- User has to set it up manually
- Not discoverable -- most people don't know this feature exists

---

## Our Recommended Strategy

```
v1 (Launch):
  Primary:   Siri Shortcut -- "Hey Siri, journal a thought"
  Secondary: Widget tap
  Bonus:     Onboarding guide for Vocal Shortcuts (custom phrase)
  Bonus:     Onboarding guide for Action Button setup
  Bonus:     Onboarding guide for Back Tap setup

v2 (Post-launch):
  Evaluate whether custom wake word is worth the battery/complexity tradeoff
  Consider Apple Watch app (raise wrist + tap = very fast)
  
v3 (If demand exists):
  Custom wake word via on-device ONNX model
  Only activated when phone is charging (solves battery problem)
```

The key insight: we don't need to BUILD a custom wake word system. iOS already has 
multiple ways to trigger shortcuts with custom phrases, buttons, and gestures. We just 
need to teach users about them. A great onboarding flow that sets up Vocal Shortcuts + 
Action Button + our Siri Shortcut gives users three zero-friction activation methods 
using built-in iOS features.

---

## Onboarding Flow (What We'll Build)

When users first open the app, we'll walk them through setting up their activation methods:

```
Screen 1: "How do you want to activate ThoughtDrop?"

Screen 2: "Say it" -- Set up Siri Shortcut
  → "Hey Siri, journal a thought" (auto-configured by App Intents)
  → Optional: Set up a Vocal Shortcut for a custom phrase

Screen 3: "Tap it" -- Add the Widget  
  → Guide to add the home screen widget

Screen 4: "Press it" -- Action Button (if iPhone 15 Pro+)
  → Guide to assign our shortcut to the Action Button

Screen 5: "You're ready. Say 'Hey Siri, journal a thought' to try it."
```

---

## Key Takeaways

1. You CANNOT make a true "Hey ThoughtDrop" that works like "Hey Siri" (Apple controls that)
2. **Vocal Shortcuts** (iOS 18) let users set any custom phrase -- closest to a custom wake word
3. **Action Button** (iPhone 15 Pro+) gives hardware-level, one-press activation
4. **Back Tap** is a clever hidden feature for silent activation
5. Custom wake word via ONNX ML is technically possible but battery + background limitations make it impractical for v1
6. Our strategy: leverage iOS's built-in activation methods and guide users through setup
7. A great onboarding flow is more valuable than a custom wake word implementation
