# Responsables y autorizaciones

Se separa a quien ejecutó, la identidad del token, la aplicación, el permiso técnico y si existe una aprobación humana distinta. No se trata un permiso como si fuera una autorización de negocio, ni a SYSTEM como si fuera Microsoft.

## Personas y cuentas

### Fausto Santana

- UPN: `admin@capitaldbgrd.onmicrosoft.com`
- Objeto: `bbbc9b6d-9aa0-477d-97e2-86b2066253cc`
- Nombre en el token: Fausto Santana
- Rol: Owner de la suscripción desde el 14 de marzo de 2023. El campo `createdBy` de esa asignación está vacío. Quién se la concedió: NO DETERMINABLE.
- Además: User Access Administrator en el ámbito `/` desde el 24 de enero de 2023. `createdBy` es su propio objeto. No hay otro aprobador en el registro de la asignación.
- Qué ejecutó, demostrado:
  - 10 de diciembre, 10:48 a.m.: encendió SQLServer y TerminalService desde el Azure Portal, IP `170.244.42.35`.
  - 11 de diciembre, 9:11 a.m.: encendió las dos VM desde Azure Android App, IP `2001:1308:2d1b:fb00:894c:bc53:fc21:1a4f`.
  - 11 de diciembre, 9:56 a.m.: reinició solo TerminalService, misma aplicación y misma IPv6. El token de esa operación trae `pwd, mfa`.
  - 11 de diciembre, desde las 11:58 a.m.: varios Run Command de diagnóstico desde el portal, IP `170.244.42.35`, anteriores a esta auditoría.
- Qué no está demostrado: que creara `\MyTaska` o copiara `conhoz.exe`. Esos eventos son de SYSTEM a las 7:10 p.m. del 10 de diciembre, y no hay un Run Command de Azure en ese minuto.
- Aprobación separada del reinicio: no aparece. La misma persona lo ejecutó con su rol de Owner y con MFA.

### Técnicos de Ingram Micro

Hay dos cuentas distintas, las dos con el nombre visible “Ingram Micro Technician” en el directorio `pringrammicrocsp.onmicrosoft.com`. No se debe tratarlas como la misma persona.

- `user_54410d667ad44934969714259360cda0@pringrammicrocsp.onmicrosoft.com` canceló la suscripción el 10 de diciembre a las 4:59 a.m. Aplicación Azure Connect PR. IP `2001:1970:48e4:5500:d8e6:98eb:7b22:2bb7`. Correlación `7ec614db-bea3-436e-82f8-8062d1e9de47`.
- `user_76a6106c76db48c19621ba1b8fe3a5e7@pringrammicrocsp.onmicrosoft.com` la reactivó a las 10:18 a.m. Aplicación Azure Portal. IP `2800:860:7212:8039:d551:f984:c8dc:62c7`. Correlación `7b193d0e-1d93-48f8-b280-a7900ace406e`.

Permiso técnico: el principal externo “Foreign Principal for 'Ingram Micro' in Role 'TenantAdmins' (CAPITAL DBG)” es Owner de la suscripción desde el 9 de marzo de 2023. `createdBy` vacío.

Aprobación de negocio dentro de esta suscripción: no hay un registro de que un administrador de La Sociedad pidiera la cancelación. NO DETERMINABLE.

Un evento “Microsoft operator” acompaña a la cancelación y a la reactivación. No trae nombre ni IP. Es el cierre de la operación de suscripción, no una edición de la VM.

## Aplicaciones y entidades de servicio

### Azure Lab Services

- Aplicación `1a14be2a-e903-4cec-99cf-b2e209259a0f`
- Objeto en este tenant `79d1ae92-1c8c-4c52-891a-c8276c1e4ba3`
- Organización de la aplicación: Microsoft (`f8cdef31-a31e-4b4a-93e4-5f571e91255a`)
- Ejecutó la desasignación de las dos VM a las 8:00 p.m. del 8, 9 y 10 de diciembre. El 10 de diciembre la correlación compartida es `98a23e92-80eb-44b4-b180-d8fd232ac676`.
- No tiene una asignación RBAC en la lista de la suscripción. El permiso visible es el calendario de auto-shutdown, habilitado, con la VM como destino.
- No hay aprobación humana de cada apagado. Quién habilitó el calendario en 2023: NO DETERMINABLE por retención.

### startstopRUN

- Identidad administrada, objeto `484fa62b-fed5-4d6c-a466-5c8079614222`, aplicación `d2745de0-6d9f-4212-ba59-af0069e463a6`
- Owner y Contributor concedidos el 20 de marzo de 2025 por el objeto de Fausto Santana.
- Ejecutó `startVMs` cada mañana laborable hasta el 9 de diciembre. No corrió el 10 ni el 11.
- La programación `encendido-lv-8am` está deshabilitada. No hay un trabajo de aprobación asociado.

### startUSER

- Objeto `11e2c707-d2a5-44c2-9584-fdd697f559eb`, aplicación `d9928abf-17da-48fa-a61c-8c28e211d792`
- Owner desde el 20 de marzo de 2025, otorgado por el objeto de Fausto Santana.
- No aparece como llamador de las operaciones del 9 al 11 de diciembre.

### Auto-apagado

- Identidad del sistema de la cuenta de Automation del mismo nombre, objeto `3f250caf-cd5c-4893-a78f-988234d0d916`
- Sin programaciones y sin trabajos recientes. El apagado real no sale de esta cuenta; sale del calendario DevTest Lab.

### Backup Management Service

- Aplicación `262044b1-e2ce-469f-a196-69ab7ada62d3`, objeto `6248fa29-ff44-4f0d-a74f-b2cba0b9e764`
- Copias de la madrugada en `vault-respaldos`. No interviene en el firewall.

### Entidades que ya no existen

`37058bbd-9285-4c44-82c7-a31ecb1f93c9` (Contributor) y `2a576dc6-580d-4793-9ef0-dabd9b8c6e95` (Owner), creadas el 20 de marzo de 2025 por el objeto de Fausto Santana. Entra ID ya no las resuelve. La asignación sigue. No se les atribuye el incidente: no fueron llamadores en estos días.

## Identidad de Windows que instaló la persistencia

- Cuenta: `LASOCIEDAD\TerminalService$`
- SID de los eventos de firewall y de registro de tareas: S-1-5-18
- Proceso que lanzó el `cmd` que lanzó `schtasks`: `C:\Windows\System\upsupx3.exe`
- No es un usuario del dominio. No es el agente de Azure. No hay IP de origen en el evento.
- Quién, sentado en un equipo, provocó que ese proceso corriera: NO DETERMINABLE con los registros leídos.

## Aprobaciones

No se consultó un almacén de tickets. En Azure no apareció una activación PIM ni una aprobación ligada al reinicio, a la cancelación ni a la creación de `\MyTaska`. La ausencia de ese registro significa que no está en las fuentes revisadas, no que alguien lo haya autorizado por otro canal.
