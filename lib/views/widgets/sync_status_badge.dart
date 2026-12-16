import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../viewmodels/sync_view_model.dart';

// show sync cloud icon
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key});

  // build the badge
  @override
  Widget build(BuildContext context) {
    // watch sync state
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AnnexColors annex = AnnexColors.of(context);

    // badge icon, label and colour
    late final IconData icon;
    late final String label;
    late final Color colour;

    // currently syncing
    if (sync.syncing) {
      icon = Icons.sync;
      label = 'Syncing';
      colour = scheme.primary;
    } else if (!sync.online) {
      icon = Icons.cloud_off;
      label = sync.pendingCount == 0 ? 'Offline' : 'Offline · ${sync.pendingCount} waiting';
      colour = annex.offline;
    } else if (sync.pendingCount == 0) {
      icon = Icons.cloud_done;
      label = 'All synced';
      colour = scheme.primary;
    } else {
      icon = Icons.cloud_upload;
      label = '${sync.pendingCount} waiting';
      colour = scheme.tertiary;
    }

    // rounded badge container
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colour.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        // icon and label row
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 16, color: colour),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: colour, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
