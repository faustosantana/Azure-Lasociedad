# Informe técnico forense

## Alcance

Suscripción Azure `409a6509-efc2-4f61-a2d3-b0ed7a212412`, tenant `4cb27b91-a6e5-4be7-b618-ae823f660259`, grupo `Máquinas_Virtuales`, cliente La Sociedad. Servidor principal TerminalService, IP `10.0.0.12`, NIC `terminalservice292`, red `TerminalService-vnet`, dominio `lasociedad.local`. Servidor adicional SQLServer, IP `10.0.0.5`. También se inventariaron la NIC huérfana `qa2012sql2014309` (`10.0.0.4`), la VPN `LA-SOCIEDAD-VPN`, el NSG, el almacén `vault-respaldos`, las cuentas de Automation y los calendarios de apagado.

Periodo de Activity Log revisado en detalle: 9 al 11 de diciembre de 2026. Change Analysis: 14 días, 200 de 203 registros. Métricas: 11 de diciembre desde el encendido. Windows: consultas de lectura por Azure Run Command el 11 de diciembre por la tarde.

## Metodología

La sesión de Azure CLI se abrió con el flujo de código de dispositivo contra el tenant indicado. La cuenta efectiva fue `admin@capitaldbgrd.onmicrosoft.com`. Esa cuenta es Owner. No se usó ese rol para cambiar nada.

Se consultaron Resource Graph, Activity Log, asignaciones RBAC, NIC, NSG efectivo, discos, extensiones, calendarios DevTest Lab, Automation y métricas. En el servidor se usó `az vm run-command invoke` con `RunPowerShellScript` solo para lectura: reglas, tareas, eventos 4688, 106, 140 y 4698, hash y firma. No se ejecutó ningún archivo encontrado. Cada invocación queda en el Activity Log.

No hubo sesión previa en el equipo del operador. El portal web no hizo falta después de autenticar la CLI.

## Infraestructura comprobada

| Recurso | Estado el 11 de diciembre |
|---|---|
| TerminalService | En ejecución, Standard_B8ms, eastus2, creada 2023-03-09, disco de SO Standard SSD 512 GB, 500 IOPS, 100 MB/s, sin identidad administrada, sin extensiones, agente de VM habilitado, actualizaciones automáticas habilitadas, zona del invitado SA Western Standard Time |
| SQLServer | En ejecución, Standard_B8ms, extensión SqlIaasExtension, IP pública `20.114.172.85` |
| IP pública de TerminalService | `20.1.174.18`, estática |
| DNS de la NIC de TerminalService | Lista vacía; la red virtual tampoco tiene DNS propio |
| DNS de la NIC de SQLServer | `10.0.0.12`, `8.8.8.8` |
| Auto-shutdown | Ambos, habilitado, 20:00 America/Santo_Domingo, creado 2023-08-05, `changedTime` el mismo día |
| Encendido entre semana | Programación `encendido-lv-8am` en la cuenta `startstopRUN`, 8:00 a.m. de lunes a viernes. `isEnabled` false. `lastModifiedTime` 2026-12-10T08:59:42Z |

## Evidencia de la causa del síntoma

A las 12:55 p.m. del 11 de diciembre el invitado mostró:

- Perfiles Domain, Private y Public del firewall: Enabled=True.
- Perfil de red Ethernet: Private. IPv4 con conectividad a Internet. IPv6 sin tráfico.
- DNS IPv4 `168.63.129.16`. DNS IPv6 `::1`.
- Las cuatro reglas descritas en el resumen, habilitadas.
- Auditoría de creación de procesos en acierto. El campo de línea de comandos de 4688 venía vacío, así que los argumentos exactos de `netsh` no están en ese evento. Sí están el proceso, el padre y el usuario.

La cadena, repetida el 11 de diciembre, es:

1. El Programador de tareas (`svchost.exe -k netsvcs -p -s Schedule`) mantiene `\MyTaska`.
2. `\MyTaska` ejecuta `conhoz.exe` como SYSTEM.
3. `conhoz.exe` crea `C:\Windows\SysWOW64\cmd.exe`.
4. `cmd.exe` crea `C:\Windows\SysWOW64\netsh.exe`.
5. El registro operativo del firewall anota a `netsh.exe` como aplicación que borra las cuatro reglas y cambia la configuración (eventos 2006 y 2003, sujeto S-1-5-18).

Horas de `cmd.exe` creado por `conhoz.exe` el 11 de diciembre: 9:15:07, 10:05:30, 11:06:17 y 12:15:41. El disparador de la tarea es cada 5 minutos; las ráfagas de `netsh` observadas en la muestra son menos frecuentes. El proceso `conhoz.exe` sí aparece más a menudo y, en la consulta en vivo, había un padre PID 5572 con hijos lanzados con el argumento `-u`.

El NSG efectivo no contiene una denegación de 445 para VirtualNetwork. La denegación de Internet es la regla predeterminada 65500. Por tanto el fallo de conexión a `10.0.0.12:445` es el firewall del invitado.

## Correlación con Azure, sin mezclar servidores

El 10 de diciembre a las 8:00:25 p.m. (2026-12-11T00:00:25Z) una sola correlación, `98a23e92-80eb-44b4-b180-d8fd232ac676`, desasignó TerminalService y SQLServer. El llamador es el objeto `79d1ae92-1c8c-4c52-891a-c8276c1e4ba3`, aplicación `1a14be2a-e903-4cec-99cf-b2e209259a0f`, nombre de directorio “Azure Lab Services”, tipo de token `app`. Resource Health: “Stopping and deallocating”, causa UserInitiated. Esa etiqueta de Azure incluye un proceso autorizado; aquí el proceso es el calendario, no una persona que haya pulsado detener en ese minuto. El mismo patrón se ve el 8 y el 9 de diciembre a las 8:00 p.m.

Ese apagado ocurrió unos 50 minutos después de instalarse `conhoz.exe`. No creó el archivo.

El 11 de diciembre:

- 9:11 a.m. Fausto Santana encendió SQLServer (correlación `3da46595-8a02-4aa2-9c56-30b5b83bf516`) y TerminalService (`7a2e6ac3-f317-4b1e-96b3-109a91084871`) con la aplicación `0c1307d4-29d6-4389-a11c-5cbe7f65d7fa` (Azure Android App en los catálogos públicos de identificadores de Microsoft; la entidad de servicio no está instanciada en el tenant, por eso `az ad sp show` no la devuelve) desde `2001:1308:2d1b:fb00:894c:bc53:fc21:1a4f`.
- 9:12 a.m. el perfil de red quedó en Private.
- 9:15 a.m. primera ráfaga de `netsh` de ese arranque.
- 9:56:24 a.m. Fausto Santana reinició solo TerminalService. Correlación `df5e601e-4744-44d2-855c-1b6605158ee6`. Aplicación Azure Android App. La misma IPv6. El token incluye `authnmethodsreferences = pwd, mfa` y `appidacr = 0` (cliente público). Resource Health: título “Rebooted by user”, causa UserInitiated, y a las 9:58 a.m. volvió a Available. El evento 1074 del invitado con “Calling CleanShutdown by wvchelper” y “Stop call” es el efecto, dentro de Windows, de ese reinicio pedido a la plataforma. No es un apagado iniciado desde el menú Inicio y no es una evacuación de host: el título de salud no es un fallo de hardware.

El encendido automático de las 8:00 a.m. no corrió el 10 ni el 11. El último trabajo `startVMs` completado es el 9 de diciembre a las 8:03 a.m., identidad `startstopRUN`. La programación figura deshabilitada con modificación a las 4:59:42 a.m. del 10 de diciembre, tres segundos después del éxito de `Microsoft.Subscription/cancel`. En ese minuto el Activity Log solo tiene la cancelación. Es ALTAMENTE PROBABLE que la cancelación dejara la programación deshabilitada. No hay un valor anterior almacenado en el recurso; la prueba de que antes estaba activa son los trabajos diarios hasta el 9 de diciembre.

La cancelación la inició `user_54410d667ad44934969714259360cda0@pringrammicrocsp.onmicrosoft.com`, nombre “Ingram Micro Technician”, aplicación Azure Connect PR `5df6650c-993e-46e2-bbc7-145ecbe4e5f0`, IP `2001:1970:48e4:5500:d8e6:98eb:7b22:2bb7`, correlación `7ec614db-bea3-436e-82f8-8062d1e9de47`. La reactivación, a las 10:18 a.m., la inició otra cuenta del mismo directorio de partner, `user_76a6106c76db48c19621ba1b8fe3a5e7@pringrammicrocsp.onmicrosoft.com`, también mostrada como “Ingram Micro Technician”, por el Azure Portal, IP `2800:860:7212:8039:d551:f984:c8dc:62c7`, correlación `7b193d0e-1d93-48f8-b280-a7900ace406e`. Hay un evento paralelo “Microsoft operator” en ambas operaciones: es el cierre de plataforma, no un ingeniero distinto que haya editado la VM.

A las 10:48 a.m. del 10 de diciembre Fausto Santana encendió las dos VM desde el Azure Portal (`c44b4083-3bb0-49c1-b47d-974e53cbdf3c`), IP `170.244.42.35`.

## Identidades

El bloqueo de SMB no lo escribió ninguna de esas identidades de Azure. Lo escribe `netsh` bajo SYSTEM, hijo de `conhoz.exe`.

No se encontró asignación de rol para el objeto de Azure Lab Services. El bloque `authorization` del deallocate no trae `role` ni `roleAssignmentId`. La autorización técnica visible es el recurso de programación, con `targetResourceId` apuntando a cada VM y `status = Enabled`. Quién pulsó guardar en agosto de 2023 queda fuera de los 90 días del Activity Log: NO DETERMINABLE. No hay un registro de aprobación por cada noche.

Fausto Santana tiene permiso de Owner para reiniciar. El reinicio de las 9:56 a.m. lo hizo él, con MFA. No hay un segundo aprobador en el registro. Tener el rol no es, por sí solo, la autorización de negocio de ese clic; lo que sí está demostrado es que la misma persona lo ejecutó.

## Causa raíz y lo que no lo es

**Causa raíz del fallo de SYSVOL, de la directiva de grupo y de la espera en el inicio de sesión, mientras el servidor está encendido:** las reglas locales que bloquean TCP 445 y 139, reescritas por `conhoz.exe` a través de `netsh`, instaladas el 10 de diciembre a las 7:10 p.m.

**Por qué antes funcionaba:** ese archivo no existía antes de las 7:10:44 p.m. del 10 de diciembre (fecha de creación del sistema de archivos). El servidor se apagó a las 8:00 p.m. El primer día laborable completo con el programa ya instalado y la máquina encendida es el 11 de diciembre. SQLServer, sin el programa, sigue con el firewall apagado y sin esas reglas.

**Factores contribuyentes:**

- DNS IPv4 del controlador en `168.63.129.16`, que no resuelve la zona interna, y perfil Private porque la detección de dominio no prospera. Afecta resolución por nombre y el perfil del firewall. No explica un rechazo a la IP `10.0.0.12` con el puerto en escucha.
- Apagado diario a las 8:00 p.m. y ausencia del encendido de las 8:00 a.m. el 11 de diciembre, porque la programación quedó deshabilitada tras la cancelación de la suscripción. Eso explica el arranque tardío de las 9:11 a.m., no el bloqueo de SMB.
- El reinicio de las 9:56 a.m. volvió a evaluar el perfil de red (otra vez Private) y la tarea volvió a correr. No instaló el programa: el archivo ya tenía fecha del día anterior.

**Descartado como causa raíz:**

- Saturación sostenida de CPU, memoria o disco. Promedio de 5 minutos de CPU máximo 83,5 % a las 9:40 a.m.; a las 12:55 p.m. estaba en 6,3 %. Memoria disponible mínima del periodo 16,1 GB. Latencia de disco máxima 16,6 ms. IOPS consumidos máximos 45 % de 500.
- NSG denegando 445 hacia la IP privada.
- Extensión de Azure, Desired State o un runbook de Automation dentro del invitado. TerminalService no tiene extensiones. Los runbooks `startVMs` y `START-VM` encienden VM; no se observó un trabajo suyo el 11 de diciembre.
- Defender como padre de `netsh`. El padre es `cmd.exe` y el abuelo es `conhoz.exe`.
- Fallo de hardware del host en el reinicio de las 9:56 a.m.

**Configuración incorrecta preexistente, sin prueba de cambio reciente:** DNS de la NIC vacío y RDP publicado en `0.0.0.0/0`.

**Evento independiente el mismo día:** cancelación y reactivación de la suscripción por Ingram Micro. No hay escrituras de red, disco ni NSG asociadas. Sí coincide al segundo con la deshabilitación aparente del encendido de las 8:00 a.m.

## Hallazgos de seguridad

Están desarrollados en `09_HALLAZGOS_DE_SEGURIDAD.md`. El controlador de dominio ejecuta una familia ya publicada (Doina / Nukesped / `Appefs` / `conhoz` / `lsma22`). Hay más de una tarea. Una de ellas apunta a `ftp.ftp0810.ru`.

## Limitaciones

- El Activity Log usado en detalle cubre del 9 al 11 de diciembre. No se descargaron los 90 días completos de lecturas. Los cambios de configuración de red se contrastaron con Change Analysis de 14 días (200 de 203 filas: solo VM, disco y NIC en los instantes de encendido y apagado) y con la ausencia de operaciones de red en el Activity Log del 9 al 11.
- El registro operativo del firewall más antiguo disponible es el 9 de diciembre a las 12:25 p.m. No permite ver si “deny tcp 445” existía en noviembre.
- El campo de línea de comandos de 4688 está vacío. La acción de `netsh` se conoce por el registro del firewall, no por el texto del comando.
- No se hizo un recuento histórico completo de perfiles Private frente a Domain desde 2025, aunque el registro de NetworkProfile existe desde el 1 de junio de 2025.
- No se consultaron los registros de inicio de sesión de Entra ID. Las IP salen del Activity Log. No se afirmó una ciudad a partir de una base externa.
- Quién copió `upsupx3.exe` al servidor no está en los eventos recuperados.
- `upsupx3.exe` y `ok.dat` ya no estaban cuando se calcularon los hash.
- Esta investigación añadió invocaciones de Run Command. Están listadas en el registro de auditoría. No forman parte del incidente.

## Conclusión técnica

El servidor deja de completar el inicio de sesión porque el malware instalado el 10 de diciembre a las 7:10 p.m. mantiene, como SYSTEM, un bloqueo local de SMB. Azure explica los apagados de las 8:00 p.m., el encendido manual y el reinicio de las 9:56 a.m., y explica por qué el 11 de diciembre no hubo encendido automático a las 8:00 a.m. Azure no escribió las reglas de firewall.
