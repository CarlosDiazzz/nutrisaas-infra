// Carga de NutriSaaS (HU-31): 50 usuarios virtuales durante 5 minutos sobre el stack de PRUEBAS.
//   · 30 nutriólogos: login → lista de pacientes → expediente → consultas, con tiempos de lectura entre pasos.
//   · 20 pacientes en la app: login móvil → plan vigente → inicio → registro de peso.
// Cuentas: 6 nutriólogos y 24 cuentas móviles (preparar.mjs). Una "sesión" es una iteración: se inicia sesión UNA vez y se hacen varias acciones (como un usuario real).
// Umbrales: p95 < 500 ms y errores < 1 %. Uso: carga/ejecutar.sh (levanta k6 en Docker con los datos de preparar.mjs)
import { check, group, sleep } from 'k6';
import http from 'k6/http';
import { Rate, Trend } from 'k6/metrics';

const BASE = __ENV.BASE_URL || 'https://localhost:8553';
const DURACION = __ENV.DURACION || '5m';
const datos = JSON.parse(open('./datos.json'));

const erroresDeNegocio = new Rate('errores_de_negocio');
const duracionLogin = new Trend('duracion_login', true);

export const options = {
  insecureSkipTLSVerify: true, // certificado interno de Caddy (solo local)
  // Los usuarios no llegan todos en el mismo segundo: 30 s de rampa hasta 50 VU y luego DURACION a 50 VU constantes.
  scenarios: {
    nutriologos: {
      executor: 'ramping-vus',
      exec: 'nutriologo',
      stages: [{ duration: '30s', target: 30 }, { duration: DURACION, target: 30 }],
    },
    pacientes: {
      executor: 'ramping-vus',
      exec: 'paciente',
      stages: [{ duration: '30s', target: 20 }, { duration: DURACION, target: 20 }],
    },
  },
  thresholds: {
    http_req_duration: ['p(95)<500'],
    http_req_failed: ['rate<0.01'],
    errores_de_negocio: ['rate<0.01'],
    'http_req_duration{grupo:login}': ['p(95)<500'],
    'http_req_duration{grupo:lista_pacientes}': ['p(95)<500'],
    'http_req_duration{grupo:expediente}': ['p(95)<500'],
    'http_req_duration{grupo:plan_vigente}': ['p(95)<500'],
    'http_req_duration{grupo:registro_peso}': ['p(95)<500'],
  },
};

const JSON_HEADERS = { 'Content-Type': 'application/json' };
const conToken = (token, grupo) => ({
  headers: { ...JSON_HEADERS, Authorization: `Bearer ${token}` },
  tags: { grupo },
});
const pausa = (min, max) => sleep(min + Math.random() * (max - min));
const elegir = (lista) => lista[Math.floor(Math.random() * lista.length)];

function verificar(respuesta, nombre, estados = [200]) {
  const bien = check(respuesta, { [`${nombre} (${estados.join('/')})`]: (r) => estados.includes(r.status) });
  erroresDeNegocio.add(!bien);
  return bien;
}

export function nutriologo() {
  // 30 VU sobre 6 cuentas de nutriólogo (5 sesiones por cuenta): cada uno ve solo los pacientes de su consultorio.
  const cuenta = datos.nutriologos[__VU % datos.nutriologos.length];
  const login = http.post(`${BASE}/api/auth/login`, JSON.stringify({ email: cuenta.email, password: cuenta.password }),
    { headers: JSON_HEADERS, tags: { grupo: 'login' } });
  duracionLogin.add(login.timings.duration);
  if (!verificar(login, 'login nutriólogo')) return sleep(5);
  const token = login.json('tokenAcceso');

  for (let accion = 0; accion < 5; accion += 1) {
    group('lista de pacientes', () => {
      const pagina = Math.floor(Math.random() * 5);
      verificar(http.get(`${BASE}/api/pacientes?page=${pagina}&size=20`, conToken(token, 'lista_pacientes')), 'lista de pacientes');
    });
    pausa(1, 3);
    const id = elegir(cuenta.pacientes);
    group('expediente', () => {
      verificar(http.get(`${BASE}/api/pacientes/${id}`, conToken(token, 'expediente')), 'datos del paciente');
      verificar(http.get(`${BASE}/api/pacientes/${id}/expediente`, conToken(token, 'expediente')), 'expediente');
      verificar(http.get(`${BASE}/api/pacientes/${id}/consultas`, conToken(token, 'expediente')), 'consultas');
    });
    pausa(2, 5);
  }
}

export function paciente() {
  const cuenta = datos.moviles[__VU % datos.moviles.length];
  const login = http.post(`${BASE}/api/auth/movil/login`, JSON.stringify({ email: cuenta.email, password: cuenta.password }),
    { headers: JSON_HEADERS, tags: { grupo: 'login' } });
  duracionLogin.add(login.timings.duration);
  if (!verificar(login, 'login móvil')) return sleep(5);
  const token = login.json('accessToken');

  for (let accion = 0; accion < 5; accion += 1) {
    group('plan vigente', () => {
      verificar(http.get(`${BASE}/api/paciente/plan`, conToken(token, 'plan_vigente')), 'plan vigente');
      verificar(http.get(`${BASE}/api/paciente/inicio`, conToken(token, 'plan_vigente')), 'inicio de la app');
    });
    pausa(1, 3);
    group('registro de peso', () => {
      const dias = 1 + Math.floor(Math.random() * 60);
      const fecha = new Date(Date.now() - dias * 86_400_000).toISOString().slice(0, 10);
      const peso = Math.round((60 + Math.random() * 30) * 10) / 10;
      verificar(http.put(`${BASE}/api/paciente/registros/${fecha}`, JSON.stringify({ pesoKg: peso }), conToken(token, 'registro_peso')),
        'registro de peso', [200, 201, 204]);
    });
    pausa(2, 5);
  }
}
