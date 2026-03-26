import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import 'background_service.dart';

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {}

Future<void> abrirPantallaSegunPayload(String? payload) async {
  if (payload == detalleEjercicioPayload) {
    navigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => const DetalleNotificacionPage()),
    );
  }
}

Future<void> initNotifications() async {
  const androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const settings = InitializationSettings(android: androidSettings);

  await notificationsPlugin.initialize(
    settings,
    onDidReceiveNotificationResponse: (response) async {
      await abrirPantallaSegunPayload(response.payload);
    },
    onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
  );

  const ejercicioChannel = AndroidNotificationChannel(
    'canal_ejercicio',
    'Rutina de ejercicio',
    description: 'Notificaciones de la rutina de ejercicio',
    importance: Importance.max,
  );

  final androidImplementation = notificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  await androidImplementation?.createNotificationChannel(ejercicioChannel);
  await androidImplementation?.requestNotificationsPermission();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Workmanager().initialize(callbackDispatcher, isInDebugMode: true);
  await initNotifications();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Rutina de Ejercicio',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F8FC),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _recordatorioActivo = false;
  bool _rutinaEnCurso = false;
  final List<String> _logs = [];

  void _log(String msg) {
    setState(() {
      _logs.insert(0, '[${TimeOfDay.now().format(context)}] $msg');
    });
  }

  Future<void> _mostrarNotificacionInmediata() async {
    await mostrarNotificacion(
      plugin: notificationsPlugin,
      id: 1,
      titulo: '🔔 Prueba inmediata',
      cuerpo: 'Si ves esto, las notificaciones sí funcionan',
    );

    _log('🔔 Notificación inmediata enviada');
  }

  Future<void> _toggleRecordatorio() async {
    if (_recordatorioActivo) {
      await cancelarTareas();
      _log('⏹ Recordatorio periódico desactivado');
    } else {
      await registrarTareaPeriodica();
      _log('✅ Recordatorio periódico activado (cada 15 min)');
    }

    setState(() {
      _recordatorioActivo = !_recordatorioActivo;
    });
  }

  Future<void> _ejecutarAhora() async {
    await ejecutarAhora();
    _log('🚀 Recordatorio en background enviado');
  }

  Future<void> _iniciarRutina() async {
    if (_rutinaEnCurso) {
      _log('⚠️ Ya hay una rutina en curso');
      return;
    }

    setState(() {
      _rutinaEnCurso = true;
    });

    _log('🏋️ Rutina iniciada');

    try {
      await iniciarRutinaSecuencial(notificationsPlugin);
      _log('✅ Rutina finalizada');
    } catch (e) {
      _log('❌ Error en la rutina: $e');
    } finally {
      if (mounted) {
        setState(() {
          _rutinaEnCurso = false;
        });
      }
    }
  }

  Future<void> _cancelarRutina() async {
    await cancelarRutinaProgramada(notificationsPlugin);

    setState(() {
      _rutinaEnCurso = false;
    });

    _log('❌ Rutina cancelada');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Rutina de Ejercicio',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: const Color(0xFFF7F8FC),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 18),
            _buildStatusCard(),
            const SizedBox(height: 18),

            _buildCard(
              title: 'Prueba básica',
              subtitle: 'Verifica que Android sí muestra notificaciones.',
              icon: Icons.notifications_active_rounded,
              color: Colors.blue,
              child: _button(
                'Mostrar notificación inmediata',
                Icons.send_rounded,
                Colors.blue.shade500,
                _mostrarNotificacionInmediata,
              ),
            ),

            const SizedBox(height: 18),

            _buildCard(
              title: 'Rutina guiada',
              subtitle: 'Envía ejercicios uno por uno con notificaciones.',
              icon: Icons.fitness_center,
              color: Colors.orange,
              child: Column(
                children: [
                  _button(
                    _rutinaEnCurso ? 'Rutina en curso...' : 'Iniciar rutina',
                    Icons.play_arrow_rounded,
                    Colors.orange.shade500,
                    _iniciarRutina,
                  ),
                  const SizedBox(height: 12),
                  _buttonOutline(
                    'Cancelar rutina',
                    Icons.cancel_rounded,
                    _cancelarRutina,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            _buildCard(
              title: 'Recordatorio en segundo plano',
              subtitle: 'Activa tareas periódicas con WorkManager.',
              icon: Icons.sync_rounded,
              color: Colors.green,
              child: Column(
                children: [
                  _button(
                    _recordatorioActivo
                        ? 'Desactivar recordatorio periódico'
                        : 'Activar recordatorio periódico',
                    _recordatorioActivo
                        ? Icons.stop_rounded
                        : Icons.sync_rounded,
                    _recordatorioActivo
                        ? Colors.red.shade400
                        : Colors.green.shade500,
                    _toggleRecordatorio,
                  ),
                  const SizedBox(height: 12),
                  _buttonOutline(
                    'Ejecutar recordatorio ahora',
                    Icons.notifications_active_rounded,
                    _ejecutarAhora,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            _buildCard(
              title: 'Log de actividad',
              subtitle: 'Muestra lo que va haciendo la aplicación.',
              icon: Icons.receipt_long_rounded,
              color: Colors.blueGrey,
              child: SizedBox(
                height: 240,
                child: _logs.isEmpty
                    ? Center(
                        child: Text(
                          'Presiona un botón y aquí aparecerá la actividad',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _logs.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 8),
                        itemBuilder: (_, i) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFD),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            _logs[i],
                            style: const TextStyle(
                              fontSize: 13,
                              fontFamily: 'monospace',
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.fitness_center,
              color: Colors.orange.shade400,
              size: 36,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Entrena con recordatorios',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Programa ejercicios y recibe notificaciones automáticas.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.orange.shade400, Colors.deepOrange.shade300],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: Colors.white24,
            child: Icon(Icons.directions_run, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _rutinaEnCurso
                  ? 'Estado: rutina en ejecución.'
                  : _recordatorioActivo
                      ? 'Estado: recordatorio periódico activado.'
                      : 'Estado: lista para iniciar una rutina o enviar recordatorios.',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _button(
    String text,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white),
        label: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  Widget _buttonOutline(
    String text,
    IconData icon,
    VoidCallback onTap,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: Colors.grey.shade800),
        label: Text(
          text,
          style: TextStyle(
            color: Colors.grey.shade800,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: BorderSide(color: Colors.grey.shade300),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}

class DetalleNotificacionPage extends StatelessWidget {
  const DetalleNotificacionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        title: const Text(
          'Detalle',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: const Color(0xFFF7F8FC),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Color(0x1AF57C00),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: Colors.orange,
                    size: 40,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'Abriste la app desde la notificación',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Aquí puedes mostrar detalles de la rutina, ejercicios realizados o mensajes motivacionales.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}