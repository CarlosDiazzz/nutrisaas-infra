# ZAP Scanning Report

ZAP by [Checkmarx](https://checkmarx.com/).


## Summary of Alerts

| Risk Level | Number of Alerts |
| --- | --- |
| High | 0 |
| Medium | 0 |
| Low | 1 |
| Informational | 3 |




## Insights

| Level | Reason | Site | Description | Statistic |
| --- | --- | --- | --- | --- |
| Low | Warning |  | ZAP warnings logged - see the zap.log file for details | 3    |
| Info | Informational | https://nutrisaas.localhost:8553 | Percentage of responses with status code 2xx | 1 % |
| Info | Informational | https://nutrisaas.localhost:8553 | Percentage of responses with status code 4xx | 98 % |
| Info | Informational | https://nutrisaas.localhost:8553 | Percentage of endpoints with content type application/problem+json | 98 % |
| Info | Informational | https://nutrisaas.localhost:8553 | Percentage of endpoints with method DELETE | 7 % |
| Info | Informational | https://nutrisaas.localhost:8553 | Percentage of endpoints with method GET | 45 % |
| Info | Informational | https://nutrisaas.localhost:8553 | Percentage of endpoints with method PATCH | 2 % |
| Info | Informational | https://nutrisaas.localhost:8553 | Percentage of endpoints with method POST | 31 % |
| Info | Informational | https://nutrisaas.localhost:8553 | Percentage of endpoints with method PUT | 13 % |
| Info | Informational | https://nutrisaas.localhost:8553 | Count of total endpoints | 92    |







## Alerts

| Name | Risk Level | Number of Instances |
| --- | --- | --- |
| Cross-Origin-Resource-Policy Header Missing or Invalid | Low | 1 |
| A Client Error response code was returned by the server | Informational | 91 |
| Authentication Request Identified | Informational | 3 |
| Non-Storable Content | Informational | Systemic |




## Alert Detail



### [ Cross-Origin-Resource-Policy Header Missing or Invalid ](https://www.zaproxy.org/docs/alerts/90004/)



##### Low (Medium)

### Description

Cross-Origin-Resource-Policy header is an opt-in header designed to counter side-channels attacks like Spectre. Resource should be specifically set as shareable amongst different origins.

* URL: https://nutrisaas.localhost:8553/api/auth/logout
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/logout`
  * Method: `POST`
  * Parameter: `Cross-Origin-Resource-Policy`
  * Attack: ``
  * Evidence: ``
  * Other Info: ``


Instances: 1

### Solution

Ensure that the application/web server sets the Cross-Origin-Resource-Policy header appropriately, and that it sets the Cross-Origin-Resource-Policy header to 'same-origin' for all web pages.
'same-site' is considered as less secured and should be avoided.
If resources must be shared, set the header to 'cross-origin'.
If possible, ensure that the end user uses a standards-compliant and modern web browser that supports the Cross-Origin-Resource-Policy header (https://caniuse.com/mdn-http_headers_cross-origin-resource-policy).

### Reference


* [ https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Cross-Origin-Embedder-Policy ](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Cross-Origin-Embedder-Policy)


#### CWE Id: [ 693 ](https://cwe.mitre.org/data/definitions/693.html)


#### WASC Id: 14

#### Source ID: 3

### [ A Client Error response code was returned by the server ](https://www.zaproxy.org/docs/alerts/100000/)



##### Informational (High)

### Description

A response code of 401 was returned by the server.
This may indicate that the application is failing to handle unexpected input correctly.
Raised by the 'Alert on HTTP Response Code Error' script

* URL: https://nutrisaas.localhost:8553/api/catalogo/alimentos/10
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/alimentos/10`
  * Method: `DELETE`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/dispositivos/token
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/dispositivos/token`
  * Method: `DELETE`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/registros/fecha
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/registros/fecha`
  * Method: `DELETE`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10`
  * Method: `DELETE`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/alergias/10
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/alergias/10`
  * Method: `DELETE`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/invitacion
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/invitacion`
  * Method: `DELETE`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10`
  * Method: `DELETE`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/bitacora%3Fpage=0&size=20
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/bitacora (page,size)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/consultorios%3Fq=q&situacion=SUSPENDIDO&planId=10&atencion=false&page=0&size=10
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/consultorios (atencion,page,planId,q,situacion,size)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/consultorios/10
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/consultorios/10`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/consultorios/10/periodos
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/consultorios/10/periodos`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/planes
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/planes`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/resumen
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/resumen`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/resumen/consultorios-por-mes%3Fmeses=6
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/resumen/consultorios-por-mes (meses)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/auth/yo
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/yo`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/catalogo/alimentos%3Fq=tortila&grupoId=10&subgrupoId=10&fuente=SMAE&page=0&size=20
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/alimentos (fuente,grupoId,page,q,size,subgrupoId)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/catalogo/alimentos/10
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/alimentos/10`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/catalogo/externo/buscar%3Ffuente=SMAE&q=apple%2520raw&page=0
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/externo/buscar (fuente,page,q)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/catalogo/externo/producto%3Fcodigo=3017620422003
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/externo/producto (codigo)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/catalogo/grupos
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/grupos`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/catalogo/tiempos-comida
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/tiempos-comida`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/catalogo/unidades
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/unidades`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/citas%3Fdesde=2027-02-15T06:00:00Z&hasta=2027-02-20T06:00:00Z&nutriologoId=10&pacienteId=10
  * Node Name: `https://nutrisaas.localhost:8553/api/citas (desde,hasta,nutriologoId,pacienteId)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/consultorio
  * Node Name: `https://nutrisaas.localhost:8553/api/consultorio`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/consultorio/horarios
  * Node Name: `https://nutrisaas.localhost:8553/api/consultorio/horarios`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/inicio/resumen
  * Node Name: `https://nutrisaas.localhost:8553/api/inicio/resumen`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/niveles-actividad
  * Node Name: `https://nutrisaas.localhost:8553/api/niveles-actividad`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/nutriologos
  * Node Name: `https://nutrisaas.localhost:8553/api/nutriologos`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/nutriologos/yo
  * Node Name: `https://nutrisaas.localhost:8553/api/nutriologos/yo`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/inicio
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/inicio`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/notificaciones%3Fpage=0&size=20
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/notificaciones (page,size)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/plan
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/plan`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/progreso%3Frango=TODO
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/progreso (rango)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/yo
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/yo`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes%3Fq=lopez&estado=ACTIVOS&page=0&size=10
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes (estado,page,q,size)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/alergias
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/alergias`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/consultas%3Fpage=0&size=10
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/consultas (page,size)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/expediente
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/expediente`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/invitacion
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/invitacion`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/planes
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/planes`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/progreso%3Frango=TODO
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/progreso (rango)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes%3Ftipo=PLANTILLA&q=q&page=0&size=20
  * Node Name: `https://nutrisaas.localhost:8553/api/planes (page,q,size,tipo)`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/distribucion
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/distribucion`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/menu
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/menu`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/pdf
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/pdf`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/suscripcion
  * Node Name: `https://nutrisaas.localhost:8553/api/suscripcion`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/suscripcion/planes
  * Node Name: `https://nutrisaas.localhost:8553/api/suscripcion/planes`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/citas/10/estado
  * Node Name: `https://nutrisaas.localhost:8553/api/citas/10/estado ()({estado})`
  * Method: `PATCH`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/notificaciones/10/leida
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/notificaciones/10/leida`
  * Method: `PATCH`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/consultorios/10/cambio-plan
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/consultorios/10/cambio-plan ()({planId})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/consultorios/10/pagos
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/consultorios/10/pagos ()({planId,meses,monto,metodo,referencia,pagadoEl,notas})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/consultorios/10/reactivar
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/consultorios/10/reactivar`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/consultorios/10/suspender
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/consultorios/10/suspender ()({motivo})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/planes
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/planes ()({nombre,precioMensual,maxPacientes,maxNutriologos,activo})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/auth/login
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/login ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/auth/movil/activar
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/movil/activar ()({email,codigo,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/auth/movil/login
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/movil/login ()({email,password})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/auth/movil/logout
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/movil/logout ()({refreshToken})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/auth/movil/refresh
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/movil/refresh ()({refreshToken})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/auth/refresh
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/refresh`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/auth/registro
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/registro ()({pesoKg,cinturaCm,notas})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `400`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/calculos/requerimiento
  * Node Name: `https://nutrisaas.localhost:8553/api/calculos/requerimiento ()({pacienteId,consultaId,formulaGeb,factorActividad,kcalObjetivo,proteinaPct,lipidosPct})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/catalogo/alimentos
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/alimentos ()({fuente,fuenteId,nombre,subgrupoId,gramosEquivalente,medidaCantidad,medidaUnidadId,energiaKcal100g,proteinaG100g,lipidosG100g,hidratosG100g})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/catalogo/externo/sugerir-porcion
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/externo/sugerir-porcion ()({subgrupoId,energiaKcal100g,proteinaG100g,lipidosG100g,hidratosG100g,gramos})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/citas
  * Node Name: `https://nutrisaas.localhost:8553/api/citas ()({pacienteId,nutriologoId,inicio,fin,motivo})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/dispositivos
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/dispositivos ()({expoPushToken,plataforma})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/notificaciones/leer-todas
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/notificaciones/leer-todas`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes ()({nombre,primerApellido,segundoApellido,fechaNacimiento,sexo,telefono,emailContacto,consentimiento})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/alergias
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/alergias ()({sustancia,tipo,observaciones})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/consultas
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/consultas ()({citaId,motivo,notas,pesoKg,tallaCm,cinturaCm,caderaCm,porcentajeGrasa})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/invitacion
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/invitacion ()({email})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/planes
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/planes ()({nombre,consultaId,plantillaId})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/activar
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/activar ()({desde})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/copiar-dia
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/copiar-dia ()({origen,destinos:[{}]})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/duplicar
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/duplicar ()({comoPlantilla,pacienteId,nombre})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/plantillas
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/plantillas ()({nombre})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/suscripcion/solicitudes
  * Node Name: `https://nutrisaas.localhost:8553/api/suscripcion/solicitudes ()({planId,comentario})`
  * Method: `POST`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/admin/planes/10
  * Node Name: `https://nutrisaas.localhost:8553/api/admin/planes/10 ()({nombre,precioMensual,maxPacientes,maxNutriologos,activo})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/catalogo/alimentos/10
  * Node Name: `https://nutrisaas.localhost:8553/api/catalogo/alimentos/10 ()({fuente,fuenteId,nombre,subgrupoId,gramosEquivalente,medidaCantidad,medidaUnidadId,energiaKcal100g,proteinaG100g,lipidosG100g,hidratosG100g})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/citas/10
  * Node Name: `https://nutrisaas.localhost:8553/api/citas/10 ()({inicio,fin})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/consultorio
  * Node Name: `https://nutrisaas.localhost:8553/api/consultorio ()({nombre,telefono,direccion,zonaHoraria})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/consultorio/horarios
  * Node Name: `https://nutrisaas.localhost:8553/api/consultorio/horarios ()([{diaSemana,horaInicio,horaFin}..])`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/nutriologos/yo
  * Node Name: `https://nutrisaas.localhost:8553/api/nutriologos/yo ()({nombre,primerApellido,segundoApellido,cedulaProfesional,especialidad})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/paciente/registros/fecha
  * Node Name: `https://nutrisaas.localhost:8553/api/paciente/registros/fecha ()({pesoKg,cinturaCm,notas})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10 ()({nombre,primerApellido,segundoApellido,fechaNacimiento,sexo,telefono,emailContacto})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/expediente
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/expediente ()({antecedentesHeredofamiliares,antecedentesPatologicos,medicamentos,habitosAlimentarios,nivelActividad,objetivo})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10 ()({nombre,consultaId,formulaGeb,factorActividad,kcalObjetivo,proteinaPct,lipidosPct})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/distribucion
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/distribucion ()({celdas:[{tiempoComida,subgrupoId,equivalentes}]})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/menu
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/menu ()({elementos:[{diaSemana,tiempoComida,alimentoId,equivalentes}]})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `401`
  * Other Info: ``


Instances: 91

### Solution



### Reference



#### CWE Id: [ 388 ](https://cwe.mitre.org/data/definitions/388.html)


#### WASC Id: 20

#### Source ID: 4

### [ Authentication Request Identified ](https://www.zaproxy.org/docs/alerts/10111/)



##### Informational (High)

### Description

The given request has been identified as an authentication request. The 'Other Info' field contains a set of key=value lines which identify any relevant fields. If the request is in a context which has an Authentication Method set to "Auto-Detect" then this rule will change the authentication to match the request identified.

* URL: https://nutrisaas.localhost:8553/api/auth/movil/activar
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/movil/activar ()({email,codigo,password})`
  * Method: `POST`
  * Parameter: `email`
  * Attack: ``
  * Evidence: `password`
  * Other Info: `userParam=email
userValue=zaproxy@example.com
passwordParam=password`
* URL: https://nutrisaas.localhost:8553/api/auth/login
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/login ()({email,password})`
  * Method: `POST`
  * Parameter: `email`
  * Attack: ``
  * Evidence: `password`
  * Other Info: `userParam=email
userValue=zaproxy@example.com
passwordParam=password`
* URL: https://nutrisaas.localhost:8553/api/auth/movil/login
  * Node Name: `https://nutrisaas.localhost:8553/api/auth/movil/login ()({email,password})`
  * Method: `POST`
  * Parameter: `email`
  * Attack: ``
  * Evidence: `password`
  * Other Info: `userParam=email
userValue=zaproxy@example.com
passwordParam=password`


Instances: 3

### Solution

This is an informational alert rather than a vulnerability and so there is nothing to fix.

### Reference


* [ https://www.zaproxy.org/docs/desktop/addons/authentication-helper/auth-req-id/ ](https://www.zaproxy.org/docs/desktop/addons/authentication-helper/auth-req-id/)



#### Source ID: 3

### [ Non-Storable Content ](https://www.zaproxy.org/docs/alerts/10049/)



##### Informational (Medium)

### Description

The response contents are not storable by caching components such as proxy servers. If the response does not contain sensitive, personal or user-specific information, it may benefit from being stored and cached, to improve performance.

* URL: https://nutrisaas.localhost:8553/api/planes/10
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10`
  * Method: `DELETE`
  * Parameter: ``
  * Attack: ``
  * Evidence: `DELETE `
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/pacientes/10/expediente
  * Node Name: `https://nutrisaas.localhost:8553/api/pacientes/10/expediente`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `no-store`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/distribucion
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/distribucion`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `no-store`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/menu
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/menu`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `no-store`
  * Other Info: ``
* URL: https://nutrisaas.localhost:8553/api/planes/10/menu
  * Node Name: `https://nutrisaas.localhost:8553/api/planes/10/menu ()({elementos:[{diaSemana,tiempoComida,alimentoId,equivalentes}]})`
  * Method: `PUT`
  * Parameter: ``
  * Attack: ``
  * Evidence: `PUT `
  * Other Info: ``

Instances: Systemic


### Solution

The content may be marked as storable by ensuring that the following conditions are satisfied:
The request method must be understood by the cache and defined as being cacheable ("GET", "HEAD", and "POST" are currently defined as cacheable)
The response status code must be understood by the cache (one of the 1XX, 2XX, 3XX, 4XX, or 5XX response classes are generally understood)
The "no-store" cache directive must not appear in the request or response header fields
For caching by "shared" caches such as "proxy" caches, the "private" response directive must not appear in the response
For caching by "shared" caches such as "proxy" caches, the "Authorization" header field must not appear in the request, unless the response explicitly allows it (using one of the "must-revalidate", "public", or "s-maxage" Cache-Control response directives)
In addition to the conditions above, at least one of the following conditions must also be satisfied by the response:
It must contain an "Expires" header field
It must contain a "max-age" response directive
For "shared" caches such as "proxy" caches, it must contain a "s-maxage" response directive
It must contain a "Cache Control Extension" that allows it to be cached
It must have a status code that is defined as cacheable by default (200, 203, 204, 206, 300, 301, 404, 405, 410, 414, 501).

### Reference


* [ https://datatracker.ietf.org/doc/html/rfc7234 ](https://datatracker.ietf.org/doc/html/rfc7234)
* [ https://datatracker.ietf.org/doc/html/rfc7231 ](https://datatracker.ietf.org/doc/html/rfc7231)
* [ https://www.w3.org/Protocols/rfc2616/rfc2616-sec13.html ](https://www.w3.org/Protocols/rfc2616/rfc2616-sec13.html)


#### CWE Id: [ 524 ](https://cwe.mitre.org/data/definitions/524.html)


#### WASC Id: 13

#### Source ID: 3


