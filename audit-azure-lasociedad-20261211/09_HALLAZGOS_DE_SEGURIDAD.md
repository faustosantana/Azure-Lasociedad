# Hallazgos de seguridad

Cliente: La Sociedad. Suscripción `409a6509-efc2-4f61-a2d3-b0ed7a212412`. Servidor afectado: TerminalService (`10.0.0.12`), controlador de dominio `lasociedad.local`.

No se declara un incidente solo por coincidencia de horarios. El hallazgo principal se apoya en archivos, tareas, eventos 4688 y 106, y un hash que coincide con una muestra pública.

## H1 — Software malicioso activo en el controlador de dominio

**Nivel: CONFIRMADO.**

El 10 de diciembre de 2026, entre las 7:10 p.m. y las 7:15 p.m. (America/Santo_Domingo), SYSTEM registró persistencia y dejó archivos no firmados:

| Objeto | Evidencia |
|---|---|
| `C:\Windows\Temp\conhoz.exe` | Creado 2026-12-10 19:10:44. Tamaño 52 583 424. Propietario SYSTEM. Sin firma. SHA-256 `18EEDB842FDB55E367F3867AC494DA20D1ECB938ADE2CDE31A21A9FAB94692A5`. El recurso de versión dice Company=Microsoft, Product=SoftEdit, OriginalFilename=Appefs.exe, FileVersion=1.0.0.4. Un binario de Microsoft iría firmado. |
| Tarea `\MyTaska` | Autor `LASOCIEDAD\TerminalService$`. Fecha de registro 2026-12-10T19:10:45. Principal S-1-5-18. Disparador cada 5 minutos desde las 19:10. Acción: `C:\windows\temp\conhoz.exe`. Estado Running a las 12:55 p.m. del 11 de diciembre. Evento 106 y 4698 del mismo segundo, sujeto S-1-5-18. |
| Cadena del firewall | `conhoz.exe` → `C:\Windows\SysWOW64\cmd.exe` → `C:\Windows\SysWOW64\netsh.exe`. Eventos 4688 de las 9:15, 10:05, 11:06 y 12:15. El evento de firewall 2006 atribuye a `netsh.exe` el borrado de “deny tcp 445”, “deny tcp 139”, “tcp all” y “tcpall”; el 2003 atribuye a `netsh.exe` el cambio de configuración. Usuario S-1-5-18. |
| Instalador | A las 19:10:45, `C:\Windows\SysWOW64\schtasks.exe` fue creado por `C:\Windows\SysWOW64\cmd.exe`, y ese `cmd.exe` fue creado por `C:\Windows\System\upsupx3.exe`, cuenta `TerminalService$`. A las 17:06 UTC del 11 de diciembre `upsupx3.exe` ya no estaba en disco. |
| `C:\Windows\inf\aspnet\lsma22.exe` | Creado 2026-12-10 19:15:16. Tamaño 1 709 568. Sin firma. SHA-256 `BA1E190E87D89FF7943CCA039F357CA8E7C37255D51ACCF49393E2F9119DEC04`. Es el mismo hash del archivo que VirusTotal documenta como soltado por `Appefs.exe` en `%windir%\inf\aspnet\lsma22.exe`, junto con `%wintmp%\conhoz.exe` y la tarea `MyTaska`. Muestra pública: https://www.virustotal.com/gui/file/dca29a95fc5af7d2d9d7ecbe3e4bb3678c42df214def153f2695f5131516724b |
| Tarea `\oka` | Registrada 19:15:15 por S-1-5-18. Ejecuta `c:\windows\inf\aspnet\lsma22.exe`. Estado Ready. |
| Tarea `\ok` | Ejecuta `rundll32.exe` con argumento `c:\windows\debug\ok.dat,ServiceMain aaaa`. `ok.dat` no estaba en disco en la última lectura. |
| Tarea `\Mysa1` | Ejecuta `rundll32.exe` con argumento `c:\windows\debug\item.dat,ServiceMain aaaa`. |
| `C:\Windows\debug\item.dat` | Creado 2026-12-10 19:15:16. Tamaño 4 122 624. Sin firma. SHA-256 `1E8441F0D32D3854E0B3801063F6015A9F09637D77B714F8E58FB8C198693A51`. |
| Tarea `\Mysa2` | Ejecuta `cmd` con un script de `ftp.exe` hacia el host `ftp.ftp0810.ru` para traer un archivo a `c:\windows\debug\item.dat`. El script incluye credenciales; no se copian en este informe. |

Dr.Web describe Trojan.Nukesped creando `%WINDIR%\temp\conhoz.exe` y la tarea `mytaska` mediante `schtasks` bajo SysWOW64: https://vms.drweb.com/virus/?i=31106925. ANY.RUN documenta que `conhoz.exe` usa `netsh` para borrar reglas, cambiar el estado del firewall y volver a agregar reglas.

El hash de `conhoz.exe` de este servidor no es el de las muestras citadas. El de `lsma22.exe` sí es idéntico. Es la misma familia, con un `conhoz.exe` distinto en bytes.

**La persona que lo copió al servidor no aparece en el evento.** El sujeto es siempre el equipo. No hay aprobación, ticket ni operación de Azure Run Command a las 7:10 p.m. del 10 de diciembre. Los Run Command de ese día empiezan el 11 de diciembre después de las 11:58 a.m., cuando Fausto Santana ya estaba diagnosticando.

SQLServer no tiene `conhoz.exe`, no tiene esas cuatro reglas y tiene el firewall deshabilitado en los tres perfiles. El hallazgo, hoy, está en TerminalService.

## H2 — El bloqueo de SMB es local y sigue activo

**Nivel: CONFIRMADO.**

Reglas en PersistentStore, todas habilitadas, perfil Any, a las 12:55 p.m. del 11 de diciembre:

- `tcp all`, entrada, permitir, TCP 0-65535, cualquier dirección.
- `deny tcp 445`, entrada, bloquear, TCP 445, cualquier dirección.
- `deny tcp 139`, entrada, bloquear, TCP 139, cualquier dirección.
- `tcpall`, salida, permitir, TCP 0-65535.

En Windows, un bloqueo gana a un permiso. “tcp all” no anula “deny tcp 445”. La conexión a la IP propia `10.0.0.12` no es loopback de `127.0.0.1` y sí pasa por el firewall. Por eso el puerto puede estar en escucha y `Test-NetConnection` a `10.0.0.12:445` falla.

El NSG efectivo `TerminalService-nsg` permite todo el tráfico de VirtualNetwork (prioridad 65000) y niega el resto desde Internet (65500). 445 desde la subred está permitido en Azure. 445 desde Internet no está abierto. El fallo contra la IP privada no es el NSG.

## H3 — Escritorio remoto y otros puertos abiertos a Internet

**Nivel: CONFIRMADO como exposición actual. No es la causa del bloqueo de SYSVOL. El uso de esa exposición como vía de entrada es NO DETERMINABLE.**

`TerminalService-nsg`, origen `0.0.0.0/0`:

- 3389 TCP (RDP)
- 443 TCP hacia `10.0.0.12`
- 80 TCP hacia `10.0.0.12`
- ICMP
- 48620, cualquier protocolo

`SQLServer-nsg` y `QA2012SQL2014-nsg` permiten 3389 desde `0.0.0.0/0`. La IP pública de TerminalService es `20.1.174.18`. No hay un cambio de estas reglas en los 200 registros de Change Analysis revisados.

## H4 — DNS del controlador apuntando al DNS de Azure

**Nivel: CONFIRMADO como estado actual. Que haya cambiado en los últimos días: no hay evidencia; el valor anterior es NO DETERMINABLE.**

La NIC `terminalservice292` tiene `dnsServers` vacío. La red `TerminalService-vnet` no tiene DNS personalizado. El invitado resuelve por IPv4 con `168.63.129.16` y por IPv6 con `::1`. `168.63.129.16` es el DNS de la plataforma y no sirve la zona `lasociedad.local`. SQLServer sí tiene `10.0.0.12` y `8.8.8.8` en su NIC.

El perfil de red el 11 de diciembre, en los dos arranques (9:12 a.m. y 9:57 a.m.), quedó en Private, tipo Unmanaged, y el evento de conectividad de dominio no cambió a verdadero. No se completó un recuento día por día desde 2025, así que no se afirma que Private sea nuevo.

## H5 — Identidades con demasiado alcance

**Nivel: CONFIRMADO como asignaciones vigentes. No se afirma que se usaran para instalar el programa.**

- `admin@capitaldbgrd.onmicrosoft.com` (Fausto Santana, objeto `bbbc9b6d-9aa0-477d-97e2-86b2066253cc`): Owner de la suscripción desde 2023-03-14. User Access Administrator en `/` desde 2023-01-24; `createdBy` es su propio objeto.
- Principal externo “Foreign Principal for Ingram Micro in Role TenantAdmins”: Owner desde 2023-03-09.
- Identidad administrada `startstopRUN` (`484fa62b-fed5-4d6c-a466-5c8079614222`): Owner y Contributor, concedidos el 2025-03-20 por el objeto de Fausto Santana.
- Identidad `startUSER` (`11e2c707-d2a5-44c2-9584-fdd697f559eb`): Owner, el mismo día, el mismo otorgante.
- Dos entidades de servicio, `37058bbd-9285-4c44-82c7-a31ecb1f93c9` (Contributor) y `2a576dc6-580d-4793-9ef0-dabd9b8c6e95` (Owner), concedidas el 2025-03-20 por el mismo otorgante, ya no existen en Entra ID. La asignación sigue.

## H6 — Lo que no es un hallazgo de intrusión

- El apagado de las 8:00 p.m. es el calendario `shutdown-computevm-TerminalService` y el de SQLServer, creados el 2023-08-05, habilitados, 20:00, zona SA Western Standard Time, aviso a `it@justech.do`. Lo ejecuta Azure Lab Services. Es una configuración del cliente, no una intrusión de Microsoft.
- El reinicio de las 9:56 a.m. del 11 de diciembre lo pidió Fausto Santana. Resource Health dice “Rebooted by user”, causa UserInitiated.
- Las copias de `vault-respaldos` de la madrugada son el servicio Backup Management Service. No restauran ni modifican el firewall.
