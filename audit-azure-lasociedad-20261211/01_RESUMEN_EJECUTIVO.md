# Resumen ejecutivo — TerminalService, La Sociedad

Audiencia: dirección de JUSTECH.  
Fecha del informe: 11 de diciembre de 2026, hora de República Dominicana (America/Santo_Domingo, UTC−4).  
Modo: solo lectura. No se modificó producción. La remediación no se ejecutó.

El repositorio de GitHub donde se publica este trabajo es público. Este informe describe un controlador de dominio con software malicioso activo. Conviene volver el repositorio privado antes de compartir el enlace.

## Respuesta directa

**Qué pasó.** TerminalService dejó de atender bien el inicio de sesión porque un programa local bloquea SMB (TCP 445 y 139) hacia el propio controlador, incluida su IP `10.0.0.12`. Sin SMB no se abre SYSVOL, la directiva de grupo no termina y Windows permanece en “Please wait for the Group Policy Client”.

**Cuándo.** El programa y su tarea aparecieron el **10 de diciembre de 2026 a las 7:10 p.m.** El servidor se apagó solo a las **8:00 p.m.** de ese día. El **11 de diciembre a las 9:11 a.m.** se volvió a encender y a las **9:15 a.m.** el programa volvió a aplicar el bloqueo. Desde entonces lo repite.

**Qué cambió.** Cambió el contenido de Windows, no la red de Azure. Aparecieron archivos no firmados y tareas programadas que no son de Microsoft. El firewall de Windows quedó activo en los tres perfiles y con reglas que niegan 445 y 139. En Azure, el 10 de diciembre a las 4:59 a.m. Ingram Micro canceló la suscripción y a las 10:18 a.m. otro técnico de Ingram Micro la reactivó. La programación de encendido de las 8:00 a.m. quedó deshabilitada en el mismo minuto de la cancelación. El DNS de la tarjeta de red y las reglas del NSG no muestran un cambio de configuración en el historial revisado.

**Quién lo cambió.** La tarea que mantiene el bloqueo la registró la cuenta del propio equipo, `LASOCIEDAD\TerminalService$` (SYSTEM), no una persona identificada. No hay un registro que atribuya esa instalación a Fausto Santana ni a Microsoft. Fausto Santana sí encendió las dos máquinas el 10 y el 11 de diciembre y reinició TerminalService el 11 a las 9:56 a.m.

**Desde dónde.** La instalación fue un proceso dentro del servidor (`C:\Windows\System\upsupx3.exe`, ya borrado). Una de las tareas contiene un script FTP hacia `ftp.ftp0810.ru`. No hay una IP de cliente en el evento de creación de la tarea. Las operaciones de Azure de Fausto Santana salieron de `170.244.42.35` (portal, 10 de diciembre) y de `2001:1308:2d1b:fb00:894c:bc53:fc21:1a4f` (aplicación Android, 11 de diciembre).

**Mediante qué aplicación.** El bloqueo lo mantiene `C:\Windows\Temp\conhoz.exe`, lanzado por la tarea `\MyTaska`, que a su vez ejecuta `C:\Windows\SysWOW64\cmd.exe` y `C:\Windows\SysWOW64\netsh.exe`. No es una extensión de Azure: TerminalService no tiene extensiones. El apagado de las 8:00 p.m. lo ejecuta la aplicación de Microsoft **Azure Lab Services**. El reinicio de las 9:56 a.m. lo ejecutó la **Azure Android App**. El encendido del 10 de diciembre a las 10:48 a.m. lo ejecutó el **Azure Portal**.

**Con qué permisos.** Dentro de Windows, SYSTEM. En Azure, Fausto Santana es Owner de la suscripción desde el 14 de marzo de 2023 y User Access Administrator en la raíz del tenant desde el 24 de enero de 2023. El reinicio de las 9:56 a.m. llevó contraseña y MFA. Azure Lab Services no tiene una asignación RBAC visible; el apagado lo permite el calendario de auto-shutdown creado el 5 de agosto de 2023. Ingram Micro tiene Owner desde el 9 de marzo de 2023 como principal externo del proveedor.

**Quién lo autorizó.** No existe un registro de aprobación humana para instalar ese programa. No existe una aprobación distinta del propio Fausto Santana para el reinicio: lo ejecutó él, con MFA. No existe en esta suscripción un registro de quién pidió a Ingram cancelarla. No existe, dentro de los 90 días del Activity Log, el nombre de quien creó el auto-shutdown en 2023.

**Por qué dejó de funcionar.** Porque la regla local “deny tcp 445” rechaza la conexión SMB a `10.0.0.12` aunque el puerto esté en escucha. SYSVOL y la directiva de grupo dependen de esa conexión. El NSG de Azure permite 445 dentro de la red virtual y lo niega desde Internet; no explica la prueba contra la IP privada. El DNS de la tarjeta (`168.63.129.16`) no resuelve `lasociedad.local` y el perfil de red queda en Private; eso estorba, pero no es lo que corta el puerto. CPU, memoria y disco no estaban saturados de forma continua.

**Sigue ocurriendo.** Sí. A las 12:55 p.m. del 11 de diciembre la tarea `\MyTaska` estaba en ejecución, `conhoz.exe` seguía en memoria y las cuatro reglas seguían activas.

**Acceso no autorizado.** Confirmado como software malicioso en el controlador de dominio, por el archivo, la tarea, la cadena de procesos y un hash idéntico a una muestra publicada. No está identificado el usuario humano que lo introdujo.

**Responsabilidad de Microsoft Azure.** El apagado de las 8:00 p.m. es el calendario que el cliente tiene activo desde 2023, ejecutado por una aplicación de Microsoft. No escribió las reglas de firewall. El reinicio de las 9:56 a.m. fue un reinicio pedido por un usuario autorizado, no una recuperación de hardware. La cancelación de la suscripción la iniciaron cuentas de Ingram Micro; el evento “Microsoft operator” es el cierre de plataforma de esa misma operación.

## Certeza

| Conclusión | Nivel |
|---|---|
| `conhoz.exe` y `\MyTaska` son quienes ejecutan `netsh` y mantienen el bloqueo de 445/139 | CONFIRMADO |
| `lsma22.exe` es el mismo archivo publicado como componente del troyano Doina/Nukesped | CONFIRMADO |
| El NSG no bloquea 445 desde la red virtual hacia `10.0.0.12` | CONFIRMADO |
| El DNS de Azure y las reglas del NSG no fueron editados en los cambios de los últimos 14 días | CONFIRMADO en ese horizonte; el valor anterior a ese horizonte es NO DETERMINABLE |
| La persona que introdujo el programa | NO DETERMINABLE |
| El firewall estaba apagado antes del 10 de diciembre a las 7:10 p.m. | NO DETERMINABLE; es ALTAMENTE PROBABLE que el programa lo activa, porque es lo que hace y porque SQLServer, sin este programa, lo tiene apagado |
| CPU, memoria o disco como causa del retraso de 30 minutos | DESCARTADO como causa raíz |
| Recuperación de hardware de Azure como causa del apagado de las 9:56 a.m. | DESCARTADO |
| Microsoft Defender como proceso que lanza `netsh` | DESCARTADO |

## Qué no se hizo

No se desactivó la tarea, no se borró ningún archivo, no se abrió ni se cerró un puerto, no se reinició el servidor y no se restauró un respaldo.
