# Registro de auditoría

Zona horaria de las horas locales: America/Santo_Domingo (UTC−4). Las horas de los comandos de esta sesión están en UTC porque el reloj de la máquina de análisis está en UTC.

## Sesión

- 2026-12-11, alrededor de las 12:49 p.m. hora dominicana: `az login --use-device-code` contra el tenant `4cb27b91-a6e5-4be7-b618-ae823f660259` terminó en la suscripción LaSociedad `409a6509-efc2-4f61-a2d3-b0ed7a212412`, usuario `admin@capitaldbgrd.onmicrosoft.com`.
- No había Azure CLI ni un perfil `~/.azure` en el equipo del operador. No se instaló software en ese equipo.
- En esta máquina de análisis se instaló Azure CLI 2.94.1 y la extensión de consulta `resource-graph`, y la CLI instaló la extensión preliminar `automation` al listar cuentas. Eso no crea recursos en Azure.
- Rol efectivo leído, no modificado: Owner en la suscripción y User Access Administrator en `/`.

## Confirmación

No se modificó la suscripción, las VM, el firewall, el DNS, el NSG, Active Directory, las tareas ni los archivos del servidor. No se reinició nada. No se creó un snapshot. No se restauró un respaldo. No se ejecutó `conhoz.exe`, `lsma22.exe`, `upsupx3.exe` ni los scripts de las tareas.

Sí se generaron registros administrativos: cada `az vm run-command invoke` y la consulta de NSG efectivo. Quedan a nombre de Fausto Santana porque esa es la cuenta que autenticó la CLI.

## Consultas de Azure

| Hora UTC aproximada | Herramienta | Qué se consultó | Resultado |
|---|---|---|---|
| 16:49 | az account show / role assignment list | Identidad y roles | Owner y User Access Administrator |
| 16:50 | az resource list, vm list, nic, nsg, vnet, public-ip, disk | Inventario | 51 recursos, 2 VM en ejecución |
| 16:51 | az resource show de los dos schedules | Auto-shutdown | Ambos Enabled, 20:00 |
| 16:51 | az vm show y extension list | Modelo de las VM | TerminalService sin extensiones; SQLServer con SqlIaasExtension |
| 16:52 | Activity Log REST, 9 al 11 de diciembre | Escrituras y acciones | 253 eventos. Archivo `activity_20261209_20261212.json`, con campos de token tachados |
| 16:53 | az ad sp show | Identidades de las aplicaciones | Azure Lab Services, Azure Portal, startstopRUN, Backup Management Service, Azure Connect PR. La app Android no está instanciada en el tenant |
| 16:54 | az automation schedule/job list | Encendido | `encendido-lv-8am` deshabilitada; último `startVMs` el 9 de diciembre |
| 17:00 | az monitor metrics list | CPU, memoria, latencia, IOPS de TerminalService | Pico de CPU 83,5 % a las 9:40 a.m.; sin saturación sostenida |
| 17:00 | az disk show | Límites del disco | 500 IOPS, 100 MB/s |
| 17:00 | az network nic list-effective-nsg | Reglas efectivas de `terminalservice292` | 445 de la red virtual permitido; 445 de Internet denegado. Esta llamada es una acción de cálculo y puede aparecer en el Activity Log |
| 17:02 | az graph query resourcechanges | 14 días | 203 registros; 200 revisados y todos son VM, disco o NIC en encendidos y apagados |

Consultas que no se hicieron o no devolvieron datos:

- Registros de inicio de sesión y de auditoría de directorio de Entra ID: no se llamó a Graph para sign-ins. Las IP salen del Activity Log.
- Activity Log completo de 90 días: no se paginó entero. La conclusión sobre DNS y NSG se limita a los 14 días de Change Analysis y a los días 9 a 11 del Activity Log.
- `az ad sp show` de `0c1307d4-29d6-4389-a11c-5cbe7f65d7fa`: la entidad no existe en el tenant. El nombre “Azure Android App” sale de catálogos públicos de identificadores, no del directorio.
- Línea de comandos dentro del evento 4688: el campo venía vacío. No se activó la auditoría de línea de comandos, porque eso sería un cambio.

## Run Command de lectura

Todas desde Azure CLI, aplicación `04b07795-8ddb-461a-bbee-02f9e1bf7b46`, IP de origen `3.41.220.72`, usuario Fausto Santana. Son de esta auditoría y no del incidente.

| Hora UTC del éxito | VM | Correlación | Script |
|---|---|---|---|
| 16:55:39 | TerminalService | `0f373aed-8716-468d-8340-9ebcd4075162` | rc1, reglas, perfil, DNS, tareas con netsh |
| 16:56:58 | TerminalService | `510e8fd0-7a67-42de-9500-cd046ebe37c1` | rc2, 4688 de netsh, eventos de firewall y de perfil de red. La salida llegó al límite de 4096 caracteres |
| 16:59:57 | TerminalService | `3f69393d-642d-4914-941f-a5ae7ca6bd7b` | rc3, padres de netsh y de cmd, antigüedad de los registros |
| 17:01:36 | TerminalService | `e140b6ff-1f54-461c-b30c-c61339307fb6` | rc4, hash y firma de conhoz, tarea MyTaska, procesos en vivo |
| 17:01:48 | SQLServer | `f701ee0e-8d13-484d-9868-c63de40ee977` | comparación: sin conhoz, sin esas reglas, firewall apagado |
| 17:04:43 | TerminalService | `c7ecfdab-d87e-4423-a956-533e7e1ef224` | rc5, autor de la tarea y eventos 106/4698. Salida truncada a 4096 |
| 17:06:26 | TerminalService | `52990e87-aa2e-4ed3-9db8-a8fe5bf0b9f5` | rc6, autor, otras tareas y schtasks |
| posterior a esa lista | TerminalService | no alcanzó a indexarse en la consulta | rc7, padre `upsupx3.exe` y argumentos de tareas; rc8, hashes |

Los Run Command de las 11:58 a.m. a las 12:34 p.m. hora dominicana (15:58 a 16:34 UTC) son anteriores, salieron del Azure Portal y de la IP `170.244.42.35`. No son de esta sesión.

## Archivos locales

Están en `08_EVIDENCIAS/`. `SHA256SUMS.txt` resume sus hashes. En `rc7_dropper_parent.json` se tachó la credencial embebida en la tarea FTP. En el Activity Log exportado se tacharon campos de token (`aio`, `rh`, `xms_rd`, `xms_ftd`, `puid`, `uti`).

## Producción

Estado al cerrar: sin cambios de configuración, sin remediación, sin reinicio, sin borrado.
