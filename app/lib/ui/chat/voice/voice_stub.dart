// Compatibility types for the removed voice-input UI. The composer keeps
// its optional `voice` parameter, but no controller is created any more.

import 'package:flutter/widgets.dart';

import '../../../voice/voice_bridge.dart';

enum VoicePhase { idle, starting, listening, transcribing }
enum VoiceEngine { system, playback }
enum VoiceLevelScale { linear, playback }

class VoiceMessage {
  const VoiceMessage(this.text, {this.openSettings = false, this.change = false});
  final String text;
  final bool openSettings;
  final bool change;
}

abstract class VoiceInputController implements Listenable {
  bool get active;
  bool get available;
  bool get holding;
  VoicePhase get phase;
  double get level;
  VoiceEngine get engine;
  VoiceBridge get bridge;
  void Function(VoiceMessage message)? get onMessage;
  set onMessage(void Function(VoiceMessage message)? value);
  void ensureFresh();
  Future<void> start({bool hold = false});
  void releaseHold({required bool interrupted});
  void cancel();
  void stop();
}

class VoiceCancelKey extends StatelessWidget {
  const VoiceCancelKey({super.key, required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class VoiceWaveform extends StatelessWidget {
  const VoiceWaveform({super.key, required this.level, required this.active});
  final double level;
  final bool active;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class VoiceBeam extends StatelessWidget {
  const VoiceBeam({
    super.key,
    required this.active,
    required this.level,
    required this.levelScale,
    required this.borderRadius,
    required this.child,
  });
  final bool active;
  final double level;
  final VoiceLevelScale levelScale;
  final double borderRadius;
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}

class VoicePressTarget extends StatelessWidget {
  const VoicePressTarget({super.key, this.onStart, this.onEnd, required this.child});
  final VoidCallback? onStart;
  final void Function(bool interrupted)? onEnd;
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}
