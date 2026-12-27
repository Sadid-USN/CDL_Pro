import AVFAudio
import Flutter
import UIKit
import StoreKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PremiumAccess") {
      let channel = FlutterMethodChannel(name: "cdl_pro/storekit", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler(PremiumAccess.handle)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "InspectionSpeech") {
      let speech = InspectionSpeech()
      let channel = FlutterMethodChannel(name: "cdl_pro/inspection_speech", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler(speech.handle)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "QuizAudio") {
      let channel = FlutterMethodChannel(name: "cdl_pro/quiz_audio", binaryMessenger: registrar.messenger())
      let audio = QuizAudio()
      channel.setMethodCallHandler { call, result in
        guard call.method == "play", let cue = call.arguments as? String else {
          result(FlutterMethodNotImplemented)
          return
        }
        result(audio.play(cue) ? nil : FlutterError(code: "audio", message: "Quiz sound unavailable", details: nil))
      }
    }
  }
}

private enum PremiumAccess {
  static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let values = call.arguments as? [String] else {
      result(FlutterError(code: "invalid_arguments", message: nil, details: nil))
      return
    }
    Task { @MainActor in
      let ids = Set(values)
      switch call.method {
      case "current", "restore":
        do {
          // Only a user-initiated restore may prompt for App Store credentials.
          if call.method == "restore" { try await AppStore.sync() }
          var active: [String: Int] = [:]
          for await entry in StoreKit.Transaction.currentEntitlements {
            guard case .verified(let item) = entry,
                  ids.contains(item.productID), item.productType == .autoRenewable,
                  item.revocationDate == nil, !item.isUpgraded,
                  var end = item.expirationDate else { continue }
            if end <= Date() {
              guard let status = await item.subscriptionStatus,
                    status.state == .inGracePeriod,
                    case .verified(let renewal) = status.renewalInfo,
                    let graceEnd = renewal.gracePeriodExpirationDate else { continue }
              end = graceEnd
            }
            let milliseconds = Int(end.timeIntervalSinceNow * 1000)
            if milliseconds > 0 { active[String(item.id)] = milliseconds }
          }
          result(active)
        } catch {
          result(FlutterError(code: "store_sync_failed", message: nil, details: nil))
        }
      case "finish":
        // Also recover transactions interrupted between delivery and finish.
        for await entry in StoreKit.Transaction.unfinished {
          if case .verified(let item) = entry, ids.contains(String(item.id)) {
            await item.finish()
          }
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

private final class QuizAudio {
  private var players: [String: AVAudioPlayer] = [:]
  private var current: AVAudioPlayer?

  func play(_ cue: String) -> Bool {
    guard ["correct", "incorrect", "passed", "failed"].contains(cue) else { return false }
    do {
      let session = AVAudioSession.sharedInstance()
      if session.category != .ambient {
        try session.setCategory(.ambient)
      }
      if players[cue] == nil {
        let path = FlutterDartProject.lookupKey(forAsset: "assets/audio/\(cue).wav")
        guard let url = Bundle.main.url(forResource: path, withExtension: nil) else { return false }
        players[cue] = try AVAudioPlayer(contentsOf: url)
      }
      guard let player = players[cue] else { return false }
      current?.stop()
      current = player
      player.currentTime = 0
      return player.play()
    } catch {
      return false
    }
  }
}

private final class InspectionSpeech: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
  private var recording: (AVAudioPlayer, FlutterResult)?
  private let speaker = AVSpeechSynthesizer()
  private var pending: (AVSpeechUtterance, FlutterResult)?
  private var wordStart = 0

  private func speak(_ text: String, voice: AVSpeechSynthesisVoice?, speed: Float, result: @escaping FlutterResult) {
    let utterance = AVSpeechUtterance(string: text)
    utterance.voice = voice
    utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.88 * speed
    wordStart = 0
    pending = (utterance, result)
    speaker.speak(utterance)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                         willSpeakRangeOfSpeechString range: NSRange,
                         utterance: AVSpeechUtterance) {
    if pending?.0 === utterance { wordStart = range.location }
  }

  override init() {
    super.init()
    speaker.delegate = self
    speaker.usesApplicationAudioSession = false
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    if call.method == "setSpeed", let value = call.arguments as? NSNumber {
      let speed = value.floatValue
      if let (player, _) = recording {
        player.rate = speed
      } else if let (current, reply) = pending {
        // Speech rate cannot change on a running utterance. Repeat the current word.
        let text = current.speechString as NSString
        let remaining = text.substring(from: min(wordStart, text.length))
        pending = nil
        speaker.stopSpeaking(at: .immediate)
        speak(remaining, voice: current.voice, speed: speed, result: reply)
      }
      result(nil)
      return
    }
    if let (player, reply) = recording {
      recording = nil
      player.stop()
      reply(false)
    }
    let previous = pending
    pending = nil
    speaker.stopSpeaking(at: .immediate)
    previous?.1(false)
    if call.method == "stop" {
      result(nil)
      return
    }
    guard let args = call.arguments as? [String: Any] else {
      result(false)
      return
    }
    let speed = (args["speed"] as? NSNumber)?.floatValue ?? 1
    if call.method == "play",
       let asset = args["asset"] as? String {
      let path = FlutterDartProject.lookupKey(forAsset: asset)
      guard let url = Bundle.main.url(forResource: path, withExtension: nil),
            let player = try? AVAudioPlayer(contentsOf: url) else {
        result(false)
        return
      }
      player.enableRate = true
      player.rate = speed
      player.delegate = self
      recording = (player, result)
      if !player.play() { finishRecording(player, success: false) }
      return
    }
    guard call.method == "speak",
          let text = args["text"] as? String, let language = args["language"] as? String,
          let voice = AVSpeechSynthesisVoice(language: language) else {
      result(false)
      return
    }
    speak(text, voice: voice, speed: speed, result: result)
  }

  private func finishRecording(_ player: AVAudioPlayer, success: Bool) {
    guard let (active, reply) = recording, active === player else { return }
    recording = nil
    reply(success)
  }

  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    finishRecording(player, success: flag)
  }

  func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
    finishRecording(player, success: false)
  }

  private func complete(_ utterance: AVSpeechUtterance, success: Bool) {
    guard let (active, result) = pending, active === utterance else { return }
    pending = nil
    result(success)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    complete(utterance, success: true)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
    complete(utterance, success: false)
  }
}
