// Cross-platform delivery of exported bytes to the user.
//
// Desktop has a native "Save as…" dialog (file_selector's getSaveLocation);
// the web has no filesystem, so an export must be handed to the browser as a
// download instead. This facade picks the right one at compile time so callers
// (Score Workshop export, …) get a working Save/Download on every platform
// instead of a save dialog that throws on web.
//
// Mobile exports open the system Share sheet. Desktop keeps the save dialog,
// and the web downloads a file. Capture an anchor before generating the export
// so iPad can present the popover even after the export picker closes.

import 'package:flutter/widgets.dart';

export 'file_delivery_io.dart'
    if (dart.library.js_interop) 'file_delivery_web.dart';
export 'file_delivery_types.dart';

Rect? exportShareAnchor(BuildContext context) {
  final overlay = Overlay.maybeOf(context)?.context.findRenderObject();
  if (overlay is! RenderBox || !overlay.hasSize) return null;
  final center = overlay.localToGlobal(overlay.size.center(Offset.zero));
  return Rect.fromCenter(center: center, width: 1, height: 1);
}
