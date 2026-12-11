# Plan de remediación — no ejecutado

Nada de lo que sigue se ha hecho. Producción sigue en NO-GO hasta una autorización expresa, posterior a la lectura de este informe.

El orden importa: si solo se quitan las reglas de firewall, `\MyTaska` las vuelve a escribir en el siguiente ciclo. Si solo se apaga la tarea y se dejan las reglas, SMB sigue bloqueado.

## 1. Contener TerminalService sin publicar SMB en Internet

**Justificación.** `conhoz.exe` y las tareas asociadas están activos en el único controlador de dominio.  
**Evidencia.** Cadena 4688, tarea `\MyTaska` en Running, hash de `lsma22.exe` idéntico a la muestra pública.  
**Riesgo.** Un controlador de dominio con este programa debe tratarse como comprometido. Cortar la tarea puede interrumpir lo que el programa estuviera haciendo además del firewall; también puede hacer que un componente intente reinstalarse.  
**Impacto a usuarios.** Durante la ventana, los inicios de sesión que ya están colgados pueden seguir fallando hasta que SMB responda. No se espera una mejora antes de quitar el bloqueo.  
**Dependencias.** Acceso de consola o Run Command con permiso para cambiar el sistema, distinto de esta auditoría. Copia previa de los archivos a un medio fuera del servidor.  
**Respaldo.** Exportar las reglas de firewall actuales. Copiar, sin ejecutar, `conhoz.exe`, `lsma22.exe` e `item.dat`. Anotar que `upsupx3.exe` y `ok.dat` ya no estaban. No restaurar la VM del controlador desde `vault-respaldos` como primer paso: un restore del único DC revierte Active Directory.  
**Procedimiento.** En ventana, y solo con autorización: deshabilitar `\MyTaska`, `\oka`, `\ok`, `\Mysa1` y `\Mysa2`; terminar los procesos `conhoz.exe` que sigan en ejecución; mover los archivos a cuarentena fuera de las rutas de inicio. No abrir el archivo.  
**Prueba previa.** Confirmar que los procesos y la tarea siguen siendo los de este informe (ruta y hash).  
**Prueba posterior.** La tarea queda Disabled y no reaparece un `conhoz.exe` nuevo a los 10 minutos.  
**Rollback.** No volver a habilitar la tarea. Si un servicio legítimo se detuvo por error, se documenta y se arranca ese servicio concreto.  
**Ventana.** Sí.  
**Autorización.** Expresa, de la dirección, además de un responsable de dominio.

## 2. Quitar el bloqueo local de 445 y 139 sin abrirlo a Internet

**Justificación.** Con la tarea ya detenida, las reglas “deny tcp 445” y “deny tcp 139” siguen impidiendo SYSVOL.  
**Evidencia.** Get-NetFirewallRule y el NSG efectivo: 445 desde VirtualNetwork ya está permitido; desde Internet lo niega la regla 65500.  
**Riesgo.** Borrar también “tcp all” es correcto, porque esa regla permite todo TCP de entrada. Hay que sustituirla por reglas mínimas, no dejar el firewall en un permiso universal.  
**Impacto.** Los inicios de sesión deberían dejar de quedarse en la directiva de grupo cuando SMB a `10.0.0.12` responda. Habrá reconexiones.  
**Dependencias.** El paso 1 terminado. Si no, el programa reescribe las reglas.  
**Respaldo.** Exportación de las reglas, hecha en el paso 1.  
**Procedimiento.** Deshabilitar o eliminar solo “deny tcp 445”, “deny tcp 139”, “tcp all” y “tcpall”. Dejar el firewall encendido. Permitir SMB (445 y 139) únicamente desde la subred del servidor y desde la propia IP del controlador, no desde Any. No crear una regla de NSG que publique 445.  
**Prueba previa.** `Test-NetConnection 10.0.0.12 -Port 445` falla y el NSG no es la causa.  
**Prueba posterior.** La misma prueba, con tiempo de espera corto, responde. Se abre `\\10.0.0.12\SYSVOL` y `\\lasociedad.local\SYSVOL` desde el propio servidor. Un inicio de sesión de prueba no permanece en el cliente de directiva de grupo.  
**Rollback.** Reimportar la exportación de reglas. No reactivar `\MyTaska`.  
**Ventana.** Sí, junto con el paso 1.  
**Autorización.** La misma.

## 3. DNS del controlador

**Justificación.** La NIC no apunta al propio DNS del dominio. `168.63.129.16` no resuelve `lasociedad.local`. Eso sostiene el perfil Private. No es la causa del rechazo a la IP, y no está demostrado que cambiara esta semana.  
**Evidencia.** NIC con `dnsServers` vacío, VNet sin DNS, invitado con `168.63.129.16` y `::1`.  
**Riesgo.** Cambiar el DNS de un controlador mal puede dejarlo sin resolución externa si el reenviador no queda bien.  
**Impacto.** Bajo si se hace después de que SMB ya funcione, y en la misma ventana.  
**Dependencias.** El servicio DNS de Windows debe estar en ejecución y la zona `lasociedad.local` debe cargar. Eso ya se observó de forma indirecta: `::1` resolvía los SRV en el diagnóstico previo. Hay que volver a comprobarlo antes del cambio.  
**Respaldo.** Anotar la configuración actual de la NIC y los reenviadores del servicio DNS.  
**Procedimiento.** En la NIC de Azure, o en el invitado si se decide no tocar todavía la NIC, el DNS IPv4 del controlador debe ser `10.0.0.12`. El reenviador del servicio DNS de Windows puede seguir siendo `168.63.129.16`. No dejar `168.63.129.16` como único DNS de la interfaz.  
**Prueba previa.** Resolución de un SRV de `_ldap._tcp.dc._msdcs.lasociedad.local` contra `10.0.0.12` y contra `::1`.  
**Prueba posterior.** La misma consulta contra el DNS de la interfaz, y el perfil de red. El perfil puede no pasar a Domain hasta un reinicio; no reiniciar sin autorización.  
**Rollback.** Devolver la NIC a DNS heredado de la red virtual.  
**Ventana.** Sí. Puede ir en la misma ventana, después del paso 2.  
**Autorización.** Aparte, porque no es indispensable para recuperar SMB si el paso 2 ya permite la IP.

## 4. Encendido de las 8:00 a.m. y apagado de las 8:00 p.m.

**Justificación.** `encendido-lv-8am` está deshabilitado desde el minuto de la cancelación del 10 de diciembre. El apagado de las 8:00 p.m. sigue activo y volverá a cortar el servicio esta noche si no se decide lo contrario.  
**Evidencia.** Schedule `isEnabled` false y `lastModifiedTime` 2026-12-10T08:59:42Z. Calendarios DevTest Lab Enabled a las 20:00.  
**Riesgo.** Volver a habilitar el encendido antes de limpiar el servidor solo adelanta el arranque de una máquina aún comprometida. Desactivar el apagado evita la caída de esta noche y deja las VM encendidas, con su costo.  
**Impacto.** Usuarios sin servidor después de las 8:00 p.m. si el calendario sigue activo.  
**Dependencias.** Decisión de negocio con Ingram Micro sobre la cancelación de esta mañana y sobre si el apagado nocturno debe existir en un controlador de dominio.  
**Respaldo.** Exportar el JSON de los dos calendarios y de la programación de Automation.  
**Procedimiento.** No reactivar `encendido-lv-8am` hasta completar los pasos 1 y 2. Decidir de forma explícita si el calendario de las 20:00 se deshabilita para estas dos VM.  
**Prueba previa.** Leer `status` del calendario inmediatamente antes.  
**Prueba posterior.** A las 8:00 p.m. del día acordado, el Activity Log no debe mostrar deallocate, o debe mostrarlo si se decidió mantenerlo.  
**Rollback.** Volver a habilitar el calendario con la misma hora y el mismo aviso a `it@justech.do`.  
**Ventana.** La decisión del apagado de esta noche es urgente porque el calendario sigue armado.  
**Autorización.** De quien administra el costo y la operación. No está cubierta por este informe.

## 5. Dominio y accesos

**Justificación.** El programa corrió como SYSTEM en el único controlador.  
**Evidencia.** H1 del informe de seguridad.  
**Riesgo.** Las cuentas privilegiadas y los secretos de dominio pueden haber quedado expuestos aunque esta auditoría no haya leído un volcado.  
**Impacto.** Un doble restablecimiento de KRBTGT y el cambio de contraseñas privilegiadas interrumpe sesiones.  
**Dependencias.** Un responsable de Active Directory. No se hace desde el firewall.  
**Respaldo.** Copia de sistema de estado ya existente en `vault-respaldos`, más un respaldo nuevo tomado después de contener y antes de tocar cuentas, si la política del cliente lo exige.  
**Procedimiento.** Tratar el DC como comprometido: revisar membresías de Administradores de dominio, restablecer contraseñas privilegiadas, planear dos restablecimientos de KRBTGT con el intervalo que marque Microsoft, y restringir el RDP que hoy acepta `0.0.0.0/0`. Bloquear la salida hacia `ftp.ftp0810.ru`. Revisar SQLServer otra vez después de la contención, aunque en esta lectura no tenía `conhoz.exe`.  
**Prueba previa.** Inventario de cuentas privilegiadas.  
**Prueba posterior.** Los inicios de sesión legítimos funcionan y las cuentas revisadas tienen contraseña nueva.  
**Rollback.** No hay rollback limpio de un restablecimiento de KRBTGT. Por eso va en una ventana propia y con quien opera el dominio.  
**Ventana.** Sí, después de recuperar SMB, no antes.  
**Autorización.** Dirección y responsable de dominio.

## Lo que no se recomienda

No desactivar el firewall entero. No publicar 445 en el NSG. No volver a habilitar `\MyTaska`. No restaurar el disco del controlador “para volver a ayer” sin un plan de Active Directory: el programa se instaló el 10 de diciembre a las 7:10 p.m., pero un restore del único DC no es una reparación menor.
