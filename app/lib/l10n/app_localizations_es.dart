// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'GATE';

  @override
  String get scanTitle => 'Buscar tu GATE';

  @override
  String get scanHint =>
      'GATE solo es accesible mientras está despierto: contacto puesto, alarma activa o un breve despertar. En reposo profundo la radio está apagada, así que pon primero el contacto.';

  @override
  String get scanStart => 'Buscar';

  @override
  String get scanStop => 'Detener búsqueda';

  @override
  String get scanning => 'Buscando…';

  @override
  String get scanEmpty =>
      'No se ha encontrado ningún GATE. Pon el contacto, quédate cerca y vuelve a buscar.';

  @override
  String scanFilterNote(String prefix) {
    return 'Solo se muestran los dispositivos llamados $prefix… con el servicio GATE.';
  }

  @override
  String get nearby => 'Cerca';

  @override
  String get lastDevice => 'Último dispositivo';

  @override
  String get connect => 'Conectar';

  @override
  String get forgetDevice => 'Olvidar dispositivo';

  @override
  String serialLabel(String serial) {
    return 'N.º de serie $serial';
  }

  @override
  String connectingTo(String name) {
    return 'Conectando con $name…';
  }

  @override
  String pairingWith(String name) {
    return 'Vinculando con $name…';
  }

  @override
  String get pairingTitle => 'Vinculación';

  @override
  String pairingHint(String pin) {
    return 'Introduce el PIN de 6 dígitos de tu GATE (por defecto $pin).';
  }

  @override
  String get pairingDialogNote =>
      'Android muestra ahora su diálogo de vinculación. Si no lo ves, revisa las notificaciones. Solo hay que vincular una vez, la vinculación se mantiene tras reinicios y el reposo profundo.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get errBluetoothOff =>
      'El Bluetooth está desactivado. Actívalo y vuelve a intentarlo.';

  @override
  String get errUnsupported => 'Este teléfono no admite Bluetooth LE.';

  @override
  String get errPermission =>
      'Falta el permiso de Bluetooth. Permite \"Dispositivos cercanos\" (Android 11 y anteriores: ubicación) para GATE en los ajustes de Android.';

  @override
  String get errTimeout =>
      'GATE no responde. ¿Está puesto el contacto y el teléfono lo bastante cerca?';

  @override
  String get errAuth =>
      'La vinculación ha fallado. Comprueba el PIN y vuelve a intentarlo. Si se borraron los teléfonos en GATE (BLE FORGET) o cambió el PIN, elimina primero GATE en los ajustes de Bluetooth de tu teléfono.';

  @override
  String get errNotGate =>
      'Este dispositivo no ofrece el servicio GATE (se necesita firmware 3 o posterior).';

  @override
  String get errFailed => 'Error de conexión.';

  @override
  String errNoAnswer(String cmd) {
    return 'GATE no ha respondido a $cmd.';
  }

  @override
  String get connectionLost => 'Conexión perdida, reconectando…';

  @override
  String get disconnect => 'Desconectar';

  @override
  String get keepScreenOn => 'Mantener la pantalla encendida';

  @override
  String get screenStaysOn =>
      'La pantalla permanece encendida mientras GATE esté conectado';

  @override
  String get screenNormal => 'La pantalla se apaga como siempre';

  @override
  String get tabHome => 'Estado';

  @override
  String get tabControl => 'Control';

  @override
  String get tabSettings => 'Ajustes';

  @override
  String get tabDevice => 'Dispositivo';

  @override
  String get waitingForData => 'Esperando datos…';

  @override
  String get on => 'ON';

  @override
  String get off => 'off';

  @override
  String get gpsFix => 'fix';

  @override
  String get gpsSearch => 'buscando';

  @override
  String get pillDoorAuto => 'PUERTA repitiendo';

  @override
  String get pillCoverageBad => 'Mala cobertura';

  @override
  String get pillLowBatt => 'Batería baja';

  @override
  String pillOutbox(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count SMS en espera',
      one: '$count SMS en espera',
    );
    return '$_temp0';
  }

  @override
  String get pillBusy => 'ocupado';

  @override
  String get cardSats => 'Satélites';

  @override
  String get cardBatt => 'Batería';

  @override
  String get gpsSearching => 'Buscando satélites';

  @override
  String get gnssOff => 'El GNSS está apagado';

  @override
  String get openInMaps => 'Abrir en Maps';

  @override
  String statusFooter(String up, int boot, int vib, String fw) {
    return 'Despierto $up · arranques $boot · golpes $vib · firmware $fw';
  }

  @override
  String get statusPolling =>
      'Actualización en directo no disponible, leyendo cada 2 s';

  @override
  String get controlIdle => 'Pulsa un botón para enviar un comando.';

  @override
  String commandRunning(String cmd) {
    return '$cmd en curso…';
  }

  @override
  String get deviceBusy => 'GATE sigue ocupado con un comando en cola';

  @override
  String get modemHint =>
      'Los comandos del módem se ponen en cola y pueden tardar hasta un minuto.';

  @override
  String get sectionDoor => 'Mando de puerta';

  @override
  String get sectionAlarm => 'Alarma';

  @override
  String get sectionGnss => 'GNSS';

  @override
  String get sectionModem => 'Módem';

  @override
  String get sectionMaintenance => 'Mantenimiento';

  @override
  String get sectionDanger => 'Zona de peligro';

  @override
  String get cmdGate => 'Pulso único';

  @override
  String get cmdSw2 => 'Segundo botón';

  @override
  String get cmdGateAuto => 'Iniciar repetición';

  @override
  String get cmdGateStop => 'Detener repetición';

  @override
  String get cmdBuzzer => 'Zumbador (2 s)';

  @override
  String get cmdGpsOn => 'GNSS encendido';

  @override
  String get cmdGpsOff => 'GNSS apagado';

  @override
  String get cmdLocate => 'Localizar (hasta 30 s)';

  @override
  String get cmdAlarmOn => 'Activar alarma';

  @override
  String get cmdAlarmOff => 'Desactivar alarma';

  @override
  String get cmdModemOn => 'Módem encendido';

  @override
  String get cmdBalance => 'Saldo prepago';

  @override
  String get cmdTestSms => 'SMS de prueba';

  @override
  String get cmdLowBattReset => 'Restablecer batería baja';

  @override
  String get cmdCoverageReset => 'Restablecer cobertura';

  @override
  String get cmdBleForget => 'Olvidar todos los teléfonos';

  @override
  String get cmdSleep => 'Reposo profundo ahora';

  @override
  String get cmdReboot => 'Reiniciar';

  @override
  String get cmdFactory => 'Restablecer valores de fábrica';

  @override
  String get confirmGeneric => '¿Estás seguro?';

  @override
  String get confirmOk => 'Ejecutar';

  @override
  String get confirmBleForget =>
      'Se borran en GATE todos los teléfonos vinculados, también este. Cada teléfono tendrá que volver a vincularse, y tendrás que eliminar GATE en los ajustes de Bluetooth de este teléfono.';

  @override
  String get confirmSleep =>
      'GATE entra ahora en reposo profundo (el contacto debe estar quitado). El Bluetooth permanece apagado hasta que despierte.';

  @override
  String get confirmReboot =>
      'GATE se reinicia. La app se vuelve a conectar después.';

  @override
  String get confirmFactory =>
      'Se borran todos los ajustes y GATE se reinicia con los valores por defecto, incluido el PIN de Bluetooth por defecto.';

  @override
  String get reload => 'Recargar';

  @override
  String get save => 'Guardar';

  @override
  String get settingsInvalid => 'Corrige los campos marcados.';

  @override
  String get settingsNoChanges => 'No hay cambios.';

  @override
  String settingsResult(String msg) {
    return 'GATE: $msg';
  }

  @override
  String settingsLoadFailed(String error) {
    return 'No se pudieron leer los ajustes: $error';
  }

  @override
  String get blepinNote =>
      'Un nuevo PIN de Bluetooth se aplica tras reiniciar GATE. Después elimina GATE en los ajustes de Bluetooth de tu teléfono y vuelve a vincularlo.';

  @override
  String get blepinRestartNote =>
      'El nuevo PIN de Bluetooth estará activo tras un reinicio.';

  @override
  String get groupPhone => 'Teléfono y SMS';

  @override
  String get groupAlarm => 'Alarma';

  @override
  String get groupParking => 'Aparcado';

  @override
  String get groupBattery => 'Batería';

  @override
  String get groupDoor => 'Mando de puerta';

  @override
  String get groupBle => 'Bluetooth';

  @override
  String get setAdmin => 'Número de teléfono del administrador';

  @override
  String get setAdminHelp =>
      'Puede enviar comandos SMS y recibe todos los mensajes';

  @override
  String get setPin => 'PIN de la SIM';

  @override
  String get setPinHelp => 'De 4 a 8 dígitos, vacío si no hay PIN';

  @override
  String get setBlepin => 'PIN de Bluetooth';

  @override
  String get setBlepinHelp => 'Exactamente 6 dígitos, activo tras un reinicio';

  @override
  String get setVibev => 'Golpes para robo';

  @override
  String get setVibevHelp => 'De 1 a 10 golpes en 10 s cuentan como robo';

  @override
  String get setEntry => 'Retardo de entrada (s)';

  @override
  String get setEntryHelp => 'De 0 a 900 s antes de que salte la alarma';

  @override
  String get setArmdel => 'Retardo de activación (min)';

  @override
  String get setArmdelHelp =>
      'De 0 a 240 min sin alarma después de quitar el contacto';

  @override
  String get setAsms => 'Intervalo de avisos de alarma (min)';

  @override
  String get setAsmsHelp => 'De 1 a 60 min mientras la alarma está activa';

  @override
  String get setAquiet => 'La alarma termina tras (min)';

  @override
  String get setAquietHelp => 'De 1 a 240 min sin movimiento';

  @override
  String get setCheck => 'Comprobación de SMS (min)';

  @override
  String get setCheckHelp => 'De 15 a 720 min mientras está aparcado';

  @override
  String get setCovretry => 'Reintento sin cobertura (h)';

  @override
  String get setCovretryHelp =>
      'De 0 a 168 h, 0 = solo cuando la moto se mueve';

  @override
  String get setBattlo => 'Batería baja (V)';

  @override
  String get setBattloHelp => 'De 9 a 13 V';

  @override
  String get setBattcr => 'Batería crítica (V)';

  @override
  String get setBattcrHelp =>
      'De 9 a 13 V, por debajo del umbral de batería baja';

  @override
  String get setGauto => 'Mando de puerta con el contacto';

  @override
  String get setGautoHelp =>
      'Activa el mando de puerta automáticamente mientras el contacto está puesto';

  @override
  String get errRequired => 'Obligatorio';

  @override
  String get errLength => 'Longitud incorrecta';

  @override
  String get errDigits => 'Solo dígitos';

  @override
  String get errExactDigits => 'Exactamente 6 dígitos';

  @override
  String get errPinDigits => 'De 4 a 8 dígitos o vacío';

  @override
  String get errRange => 'Fuera de rango';

  @override
  String get errNumber => 'No es un número';

  @override
  String get errCritAboveLow =>
      'Debe estar por debajo del umbral de batería baja';

  @override
  String get infoTitle => 'Información del dispositivo';

  @override
  String get infoSerial => 'N.º de serie';

  @override
  String get infoFw => 'Firmware';

  @override
  String get infoBuild => 'Compilación';

  @override
  String get infoHw => 'Hardware';

  @override
  String get infoCores => 'Núcleos de CPU';

  @override
  String get infoHeap => 'Heap libre';

  @override
  String get infoSketch => 'Tamaño del firmware';

  @override
  String get infoFree => 'Espacio libre para la app';

  @override
  String get infoWakes => 'Despertares temporizador / movimiento / contacto';

  @override
  String get infoNonet => 'Despertares sin red';

  @override
  String get infoSms => 'SMS recibidos / enviados';

  @override
  String get infoLastNet => 'Última red';

  @override
  String get infoLastSms => 'Último SMS';

  @override
  String get infoUptime => 'Tiempo total despierto';

  @override
  String uptimeValue(int days, int hours, int minutes) {
    return '$days d $hours h $minutes min';
  }

  @override
  String get never => 'nunca';

  @override
  String minutesAgo(int minutes) {
    return 'hace $minutes min';
  }

  @override
  String get logClear => 'Borrar';

  @override
  String get logEmpty => 'Aún no hay líneas de registro';

  @override
  String get otaTitle => 'Actualización de firmware';

  @override
  String get otaHint =>
      'Usa la imagen de aplicación simple GATE_vX.Y.Z.bin. La imagen combinada para una placa vacía se rechaza. Las actualizaciones solo funcionan por Bluetooth, mantén el teléfono cerca.';

  @override
  String get otaPick => 'Elegir .bin';

  @override
  String otaFile(String name, String size) {
    return '$name ($size kB)';
  }

  @override
  String get otaStart => 'Iniciar actualización';

  @override
  String get otaAbort => 'Cancelar';

  @override
  String otaConfirm(String name) {
    return '¿Subir $name a GATE? Mantén el teléfono cerca y el contacto puesto hasta que termine.';
  }

  @override
  String get otaErrName =>
      'Parece una imagen combinada, de bootloader o de partición. Usa la imagen de aplicación simple GATE_vX.Y.Z.bin.';

  @override
  String get otaErrMagic =>
      'No es una imagen de aplicación ESP32 (el primer byte no es 0xE9).';

  @override
  String get otaErrEmpty => 'El archivo está vacío.';

  @override
  String get otaErrTooLarge => 'El archivo es demasiado grande para GATE.';

  @override
  String get otaStarting => 'Preparando la actualización…';

  @override
  String otaSending(
    String percent,
    String sent,
    String total,
    String speed,
    String eta,
  ) {
    return '$percent % · $sent de $total kB · $speed kB/s · quedan $eta';
  }

  @override
  String get otaVerifying => 'GATE está verificando la imagen…';

  @override
  String get otaDone =>
      'Actualización terminada. GATE se reinicia ahora, la app se vuelve a conectar.';

  @override
  String otaFailed(String msg) {
    return 'La actualización ha fallado: $msg. El firmware anterior sigue funcionando.';
  }

  @override
  String get otaAborted =>
      'Actualización cancelada. El firmware anterior sigue funcionando.';

  @override
  String get otaRestartNote =>
      'GATE se reinicia tras una actualización correcta, la conexión se corta unos segundos. El mando de puerta sigue funcionando durante la actualización.';

  @override
  String get tabLog => 'Registro';

  @override
  String get logFilterAll => 'Todo';

  @override
  String get logFilterErrors => 'Errores';

  @override
  String get logFilterWarnings => 'Avisos';

  @override
  String get logFilterSms => 'SMS';

  @override
  String get logFilterGnss => 'GNSS';

  @override
  String get logFilterBle => 'BLE';

  @override
  String get logFilterMotion => 'Movimiento';

  @override
  String get logPause => 'Pausar desplazamiento automático';

  @override
  String get logResume => 'Reanudar desplazamiento automático';

  @override
  String logLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas, en directo',
      one: '$count línea, en directo',
    );
    return '$_temp0';
  }

  @override
  String logPausedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En pausa, $count líneas',
      one: 'En pausa, $count línea',
    );
    return '$_temp0';
  }

  @override
  String get logCopy => 'Copiar todo';

  @override
  String get logCopied => 'Registro copiado al portapapeles';

  @override
  String get logShare => 'Compartir';

  @override
  String get logShareSubject => 'Registro de GATE';

  @override
  String get logNoMatch => 'No hay líneas para este filtro';

  @override
  String get appLanguage => 'Idioma de la app';

  @override
  String get languageSystem => 'Idioma del sistema';
}
