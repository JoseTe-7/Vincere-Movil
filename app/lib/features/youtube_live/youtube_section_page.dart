import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

/// Entry point for the two independent YouTube workflows.
class YoutubeSectionPage extends StatelessWidget {
  const YoutubeSectionPage({super.key});

  static const _red = Color(0xFFE53935);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,title: const Text('YouTube')),
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF061426), Color(0xFF0A2342), Color(0xFF12365C)])),
          child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          children: [
            _YoutubeOption(
              icon: Icons.live_tv,
              title: 'Directo de YouTube',
              description: 'Conéctate a un directo y guarda jugadas mientras se emite.',
              onTap: () => context.push('/youtube/live'),
            ),
            const SizedBox(height: 14),
            _YoutubeOption(
              icon: Icons.video_library_outlined,
              title: 'Vídeo terminado de YouTube',
              description: 'Introduce la URL de un vídeo, revísalo a distintas velocidades y crea cortes etiquetados.',
              onTap: () => context.push('/youtube/finished'),
            ),
          ],
        )),
      );
}

class _YoutubeOption extends StatelessWidget {
  const _YoutubeOption({required this.icon, required this.title, required this.description, required this.onTap});

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          leading: Icon(icon, color: YoutubeSectionPage._red, size: 36),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Text(description)),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}
