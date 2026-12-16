import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../viewmodels/sync_view_model.dart';

// show offline strip
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  // build the strip
  @override
  Widget build(BuildContext context) {
    // watch sync state
    final SyncViewModel sync = context.watch<SyncViewModel>();
    final AnnexColors annex = AnnexColors.of(context);

    // message for the user
    final String message = sync.pendingCount == 0
        ? 'You are offline. You can still add and edit; it syncs when you are back.'
        : sync.pendingCount == 1
            ? 'You are offline. 1 change is saved on this phone.'
            : 'You are offline. ${sync.pendingCount} changes are saved on this phone.';

    // slide in and out instead of jumping
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: sync.online
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              color: annex.offlineContainer,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              // icon and text row
              child: Row(
                children: <Widget>[
                  Icon(Icons.cloud_off, size: 18, color: annex.onOfflineContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      message,
                      style: TextStyle(fontSize: 13, color: annex.onOfflineContainer),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
