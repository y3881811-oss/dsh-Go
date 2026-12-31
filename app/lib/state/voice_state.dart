// Minimal voice provider kept for the skydive probe: the voice UI and chat
// dictation are removed, the platform bridge seam remains.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../voice/voice_bridge.dart';

final voiceBridgeProvider = Provider<VoiceBridge>((ref) => MethodChannelVoiceBridge());
