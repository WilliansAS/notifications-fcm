import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:turismo_notifications/features/home/providers.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:turismo_notifications/features/home/pages/promo_page.dart';
import 'dart:developer';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  static const destinos = [
    {
      'nombre': 'Cancún',
      'tipo': 'Playa',
      'imagen':
          'https://cdn.aarp.net/content/dam/aarp/travel/international/2022/07/1140-cancun-hotels.jpg',
    },
    {
      'nombre': 'Tulum',
      'tipo': 'Zona arqueológica',
      'imagen':
          'https://lalotourscancun.com/wp-content/uploads/2019/03/Tulum-2-2.jpg',
    },
    {
      'nombre': 'Bacalar',
      'tipo': 'Laguna',
      'imagen': 'https://www.mexicotoptravel.com.mx/images/bacalar-lagoon.jpg',
    },
    {
      'nombre': 'Isla Mujeres',
      'tipo': 'Isla',
      'imagen':
          'https://www.cataloniahotels.com/es/blog/wp-content/uploads/2020/01/de-costa-a-isla-mujeres-1920x1239.jpg',
    },
  ];

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  String? token;

  @override
  void initState() {
    super.initState();
    _getToken();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final initialData = ref.read(navigationDataProvider);
      if (initialData != null) {
        log('HomePage[initState]: Datos iniciales encontrados. Navegando...');
        _handleNavigation(initialData);
        ref.read(navigationDataProvider.notifier).state = null;
      }
    });
  }

  Future<void> _getToken() async {
    token = await FirebaseMessaging.instance.getToken();
    print('FCM token: $token');
    if (mounted) {
      setState(() {});
    }
  }

  void _handleNavigation(Map<String, dynamic> data) {
    if (!context.mounted) return;
    log('HomePage[_handleNavigation]: Navegando con datos: $data');

    if (data['screen'] == 'promo') {
      final destino = data['destino'] ?? 'Oferta General';
      final precio = data['precio'] ?? '¡Gratis!';
      final validez = data['validez'] ?? 'Preguntar en sitio';
      final imagen =
          data['imagen'] ??
          data['imageUrl'] ??
          'https://placehold.co/600x400?text=Promo';

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PromoPage(
            destino: destino,
            precio: precio,
            validez: validez,
            imagenUrl: imagen,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final badge = ref.watch(badgeCountProvider);

    ref.listen(navigationDataProvider, (previous, next) {
      if (next != null) {
        log('HomePage[ref.listen]: Nuevos datos recibidos. Navegando...');
        _handleNavigation(next);
        ref.read(navigationDataProvider.notifier).state = null;
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text('Destinos ($badge)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () async {
              // Botón de notificación simple
              await ref
                  .read(notificationServiceProvider)
                  .showLocal(
                    title: 'Novedad turística',
                    body: 'Nueva promo en Quintana Roo 🌴',
                  );
              ref.read(badgeCountProvider.notifier).state++;
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.separated(
              itemCount: HomePage.destinos.length,
              separatorBuilder: (_, __) => const Divider(height: 0),
              itemBuilder: (_, i) {
                final d = HomePage.destinos[i];
                return ListTile(
                  leading: const Icon(Icons.place),
                  title: Text(d['nombre']!),
                  subtitle: Text(d['tipo']!),

                  onTap: () async {
                    await ref
                        .read(notificationServiceProvider)
                        .showBigPicture(
                          title: '¡Explora ${d['nombre']}!',
                          body: 'Descubre ${d['nombre']} (${d['tipo']})',
                          imageUrl: d['imagen']!,
                          data: {'screen': 'promo', 'destino': d['nombre']!},
                        );
                    ref.read(badgeCountProvider.notifier).state++;
                  },
                );
              },
            ),
          ),

          // Panel de Pruebas de FCM
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              border: Border(top: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Panel de Pruebas FCM',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Token FCM:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SelectableText(
                  token ?? 'Cargando token...',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.topic, size: 18),
                  label: const Text('Suscribirse a "ofertas"'),
                  onPressed: () async {
                    await FirebaseMessaging.instance.subscribeToTopic(
                      'ofertas',
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Suscrito al tópico "ofertas"'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
