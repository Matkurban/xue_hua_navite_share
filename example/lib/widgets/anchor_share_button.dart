import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_navite_share/xue_hua_navite_share.dart';

/// Button that automatically computes its global [Rect] as a [ShareAnchorRect]
/// so popover share sheets on macOS and iPadOS anchor directly to this button.
class AnchorShareButton extends StatelessWidget {
  const AnchorShareButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.filled = true,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final ValueChanged<ShareAnchorRect?> onPressed;
  final bool filled;
  final bool enabled;

  ShareAnchorRect? _resolveAnchorRect(BuildContext context) {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return null;
    }
    final offset = renderObject.localToGlobal(Offset.zero);
    return ShareAnchorRect.fromRect(offset & renderObject.size);
  }

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (buttonContext) {
        final handler = enabled
            ? () => onPressed(_resolveAnchorRect(buttonContext))
            : null;
        if (filled) {
          return FilledButton.icon(
            onPressed: handler,
            icon: Icon(icon, size: 18),
            label: Text(label),
          );
        }
        return OutlinedButton.icon(
          onPressed: handler,
          icon: Icon(icon, size: 18),
          label: Text(label),
        );
      },
    );
  }
}
