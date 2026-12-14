/// Web build flavor, set at compile time.
///
/// `--dart-define=VINCERE_WEB_FLAVOR=lan` builds the offline Viewer bundle that the Camera serves
/// on the local network (no Google, no cloud, no Internet; see `tool/build_apk`). Without it a web
/// build is the full Web App.
///
/// Every construction of a cloud service (Drive, CloudAuth, sync) must go behind this constant
/// (`kIsLanViewer ? Disabled… : …`) so the compiler drops that code from the LAN bundle.
const kIsLanViewer = String.fromEnvironment('VINCERE_WEB_FLAVOR') == 'lan';
