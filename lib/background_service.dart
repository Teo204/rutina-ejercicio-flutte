import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

const String ejercicioTaskName = 'ejercicioTask';
const String detalleEjercicioPayload = 'detalle_ejercicio';

final FlutterLocalNotificationsPlugin backgroundNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> initBackgroundNotifications() async {
  const androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const settings = InitializationSettings(android: androidSettings);

  await backgroundNotificationsPlugin.initialize(settings);

  const ejercicioChannel = AndroidNotificationChannel(
    'canal_ejercicio',
    'Rutina de ejercicio',
    description: 'Notificaciones de la rutina de ejercicio',
    importance: Importance.max,
  );

  await backgroundNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(ejercicioChannel);
}

Future<void> mostrarNotificacion({
  required FlutterLocalNotificationsPlugin plugin,
  required int id,
  required String titulo,
  required String cuerpo,
}) async {
  const androidDetails = AndroidNotificationDetails(
    'canal_ejercicio',
    'Rutina de ejercicio',
    channelDescription: 'Notificaciones de la rutina de ejercicio',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    icon: '@mipmap/ic_launcher',
  );

  await plugin.show(
    id,
    titulo,
    cuerpo,
    const NotificationDetails(android: androidDetails),
    payload: detalleEjercicioPayload,
  );
}

Future<void> mostrarNotificacionBackground({
  required String titulo,
  required String cuerpo,
}) async {
  await mostrarNotificacion(
    plugin: backgroundNotificationsPlugin,
    id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    titulo: titulo,
    cuerpo: cuerpo,
  );
}

String horaFormateada(DateTime fecha) {
  int hora = fecha.hour;
  final periodo = hora >= 12 ? 'PM' : 'AM';
  hora = hora % 12;
  if (hora == 0) hora = 12;
  final minutos = fecha.minute.toString().padLeft(2, '0');
  return '$hora:$minutos $periodo';
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    await initBackgroundNotifications();

    if (taskName == ejercicioTaskName) {
      final hora = horaFormateada(DateTime.now());

      await mostrarNotificacionBackground(
        titulo: '🏃 Recordatorio de ejercicio',
        cuerpo: 'Es momento de moverte. Aviso enviado a las $hora',
      );
    }

    return Future.value(true);
  });
}

Future<void> registrarTareaPeriodica() async {
  await Workmanager().registerPeriodicTask(
    'ejercicio-periodico',
    ejercicioTaskName,
    frequency: const Duration(minutes: 15),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
  );
}

Future<void> cancelarTareas() async {
  await Workmanager().cancelAll();
}

Future<void> ejecutarAhora() async {
  await Workmanager().registerOneOffTask(
    'ejercicio-inmediato-${DateTime.now().millisecondsSinceEpoch}',
    ejercicioTaskName,
  );
}

Future<void> iniciarRutinaSecuencial(
  FlutterLocalNotificationsPlugin plugin,
) async {
  await mostrarNotificacion(
    plugin: plugin,
    id: 101,
    titulo: '🏁 Inicio de rutina',
    cuerpo: 'Comienza con calentamiento durante 30 segundos',
  );

  await Future.delayed(const Duration(seconds: 10));
  await mostrarNotificacion(
    plugin: plugin,
    id: 102,
    titulo: '💪 Ejercicio 1',
    cuerpo: 'Haz 15 flexiones',
  );

  await Future.delayed(const Duration(seconds: 10));
  await mostrarNotificacion(
    plugin: plugin,
    id: 103,
    titulo: '🔥 Ejercicio 2',
    cuerpo: 'Haz 20 abdominales',
  );

  await Future.delayed(const Duration(seconds: 10));
  await mostrarNotificacion(
    plugin: plugin,
    id: 104,
    titulo: '🦵 Ejercicio 3',
    cuerpo: 'Haz 20 sentadillas',
  );

  await Future.delayed(const Duration(seconds: 10));
  await mostrarNotificacion(
    plugin: plugin,
    id: 105,
    titulo: '🧘 Ejercicio 4',
    cuerpo: 'Mantén plancha por 30 segundos',
  );

  await Future.delayed(const Duration(seconds: 10));
  await mostrarNotificacion(
    plugin: plugin,
    id: 106,
    titulo: '✅ Rutina terminada',
    cuerpo: 'Buen trabajo. Terminaste tu rutina',
  );
}

Future<void> cancelarRutinaProgramada(
  FlutterLocalNotificationsPlugin plugin,
) async {
  for (int id = 101; id <= 106; id++) {
    await plugin.cancel(id);
  }
}