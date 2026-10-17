# Codificación del Sprint 2 (insumo del Capítulo IV, Iteración 2)

Resumen de las clases principales de cada historia y cinco fragmentos de código con el principio o patrón que aplican. Las rutas son relativas a `nutrisaas-backend/src/main/java/mx/nutrisaas/` (backend) y `nutrisaas-web/src/` (web). Los diagramas están en [`diagramas/`](diagramas/).

## 1. Clases principales por historia

### HU-14 · Cálculo automático de IMC (3 pts)

| Clase | Responsabilidad |
|---|---|
| `calculos/dominio/CalculadoraImc` | `peso ÷ talla²` con un decimal y su clasificación de la OMS (se clasifica el valor ya redondeado, como lo ve el nutriólogo). |
| `calculos/dominio/ClasificacionImc` | Enumeración con etiqueta en español y variante de insignia (`info`, `ok`, `aviso`, `error`). |
| `calculos/dominio/Imc` | `record` con el valor y la clasificación; `Medicion.imc()` lo calcula al responder, nunca se guarda. |
| `calculos/dominio/CalculadoraEdad` | Años cumplidos a una fecha; `Paciente.edadAl()` delega aquí. |

### HU-15 · Gasto energético (5 pts)

| Clase | Responsabilidad |
|---|---|
| `calculos/dominio/FormulaGeb` | Interfaz de la estrategia: `codigo()`, `nombre()` y `calcular(sexo, peso, talla, edad)`. |
| `HarrisBenedict`, `HarrisBenedictRevisada`, `MifflinStJeor` | Una clase por ecuación, sin dependencias. |
| `CatalogoFormulasGeb` | Resuelve la fórmula por el código guardado en `formula_geb`; código desconocido → `CalculoInvalidoException` (400). |
| `CalculadoraEnergia` | `GET = GEB × factor` y la regla del factor (1.00–2.50). |
| `config/CalculosConfig` | Registra solo toda clase que implemente `FormulaGeb`: agregar una fórmula es agregar una clase. |
| `calculos/service/impl/CalculoRequerimientoServiceImpl` | Vista previa: carga paciente, consulta y nivel de actividad **del consultorio del JWT** y llama al dominio. No guarda nada. |
| `calculos/controller/CalculoController` | `POST /api/calculos/requerimiento`. |

### HU-16 · Distribución de macronutrientes (3 pts)

| Clase | Responsabilidad |
|---|---|
| `calculos/dominio/DistribucionMacros` | `record` (kcal, % proteínas, % lípidos). Valida las reglas duras de la base (kcal 600–6000, % > 0, suma < 100) y calcula hidratos %, gramos y kcal. |
| `Macronutriente`, `AvisoRango` | Rangos AMDR y avisos (fuera de rango es aviso, no error). |
| `web: features/planes/components/RequerimientoPaso` | Paso 1 del editor: React Hook Form + Zod con las mismas reglas, vista previa en vivo con pausa de 300 ms. |

### HU-17 · Catálogo SMAE (8 pts)

| Clase | Responsabilidad |
|---|---|
| `catalogo/domain/*` | Entidades `GrupoAlimento`, `SubgrupoAlimento`, `UnidadMedida`, `TiempoComida` (solo lectura) y `Alimento`. |
| `catalogo/repository/AlimentoRepository` | Búsqueda con `pg_trgm` (tolera «tortila») y filtros; globales más los del consultorio. |
| `catalogo/service/impl/CatalogoServiceImpl` | Grupos, unidades y tiempos en caché; búsqueda paginada. |
| `web: features/catalogo` | Pantalla «Alimentos SMAE»: buscador con pausa de 300 ms, chips por grupo, subgrupo y paginación de 20. |

### HU-18 · Distribución de equivalentes y activación (5 pts)

| Clase | Responsabilidad |
|---|---|
| `planes/domain/PlanAlimentacion` | Entidad: requerimiento y vigencia; `estado(hoy)`, `esEditable()`, `activar()`, `cerrar()`. El estado, los hidratos y los totales **no** se guardan. |
| `DistribucionEquivalente`, `MenuAlimento` | Filas con llave natural compuesta (`@EmbeddedId`). |
| `calculos/dominio/CalculadoraDistribucion` | Totales, energía por tiempo y adecuación (90–110 %); dominio puro. |
| `planes/service/impl/PlanServiceImpl` | Crear borrador, requerimiento, cuadrícula y **activación** con cierre del plan anterior. |
| `shared/concurrencia/ReintentoPorConflicto` | Repite la operación completa ante deadlock (40P01/40001); la restricción `planes_un_vigente` cubre las carreras (409). |
| `web: DistribucionPaso`, `CeldaNumerica`, `BarraProgreso` | Cuadrícula con teclado, totales y adecuación en vivo. |

### HU-19 · Constructor de menús (8 pts)

| Clase | Responsabilidad |
|---|---|
| `planes/service/impl/MenuServiceImpl` | Reemplaza el menú completo, suma repetidos, valida y arma contadores y avisos. |
| `planes/service/ReglasAlergenos` | Relaciona alergias con alimentos (sin acentos ni mayúsculas) con el diccionario `nutrisaas.alergenos` de `application.yml`. |
| `planes/mapper/FormatoPorcion` | Cantidad × equivalentes con fracciones legibles (`2 piezas`, `⅓ taza`). |
| `web: MenuPaso`, `PanelAlimentos`, `AlimentoArrastrable`, `TiempoDelMenu` | Arrastrar y soltar con `@dnd-kit`, botón «Agregar» accesible, guardado con pausa de 800 ms y reversión si falla. |
| `web: utils/menu.js` | Lógica pura: agregar, mover, cambiar equivalentes, quitar y contadores provisionales. |

### HU-20 · Plantillas (5 pts)

| Clase | Responsabilidad |
|---|---|
| `planes/service/DuplicadorPlan` | **Única** implementación de «copiar un plan»: duplicar, crear desde plantilla y guardar como plantilla. |
| `planes/service/impl/PlanGestionServiceImpl` | Listado por tipo con búsqueda, plantilla vacía, duplicar y eliminar (409 si está activado). |
| `PlanAlimentacion.puedeModificarla` | Una plantilla es del consultorio, pero solo su autor la edita o elimina (403). |
| `web: PlanesPage`, `UsarConPacienteModal`, `PlantillasTabla` | Listado, «Usar con paciente», duplicar y eliminar. |

### HU-21 · PDF del plan (5 pts)

| Clase | Responsabilidad |
|---|---|
| `planes/service/impl/PlanPdfServiceImpl` | Arma el `PlanPdfModelo` ya formateado (cantidades multiplicadas, fechas en español) y registra `DESCARGAR_PLAN_PDF`. |
| `planes/pdf/GeneradorPdfPlan` / `OpenHtmlToPdfGeneradorPlan` | Puerto y adaptador: Thymeleaf (XHTML con tablas) + OpenHTMLtoPDF, fuente Inter incrustada. |
| `web: VistaPreviaPaso`, `HojaPlan`, `ActivarPlanModal` | Paso 4: hoja en HTML con la estructura del PDF, descarga con `blob` y activación con aviso del plan que se cierra. |

### HU-22 · Importar alimentos de bases abiertas (5 pts, agregada durante el Sprint)

| Clase | Responsabilidad |
|---|---|
| `catalogo/externo/FuenteAlimentosExterna` | Puerto hacia una base abierta; `UsdaFdcAdaptador` y `OpenFoodFactsAdaptador` lo implementan. |
| `ProtectorExterno` | `RateLimiter` por debajo del límite oficial y `CircuitBreaker`; cualquier falla se traduce en 503. |
| `BuscadorExterno` | Búsquedas y productos con caché de 24 h. |
| `calculos/dominio/CalculadoraPorcionEquivalente` | Gramos de un equivalente a partir de los nutrientes por 100 g. |
| `catalogo/service/impl/AlimentoConsultorioServiceImpl` | Importa, edita y elimina alimentos del consultorio (nunca los del SMAE). |

## 2. Fragmentos y principios

### 2.1 `FormulaGeb` y Mifflin-St Jeor · patrón **Estrategia** y principio **abierto/cerrado**

Cada ecuación es una estrategia intercambiable. El catálogo y el servicio solo conocen la interfaz: agregar una fórmula nueva no modifica ninguna clase existente (`CalculosConfig` registra sola toda implementación de `FormulaGeb`).

```java
public interface FormulaGeb {

    /** Código que se guarda en {@code planes_alimentacion.formula_geb}. */
    String codigo();

    /** Nombre para mostrar. */
    String nombre();

    /**
     * @return GEB sin redondear; se redondea solo al presentar
     */
    BigDecimal calcular(Sexo sexo, BigDecimal pesoKg, BigDecimal tallaCm, int edadAnios);
}
```

```java
public final class MifflinStJeor implements FormulaGeb {

    private static final BigDecimal POR_KG = BigDecimal.TEN;
    private static final BigDecimal POR_CM = new BigDecimal("6.25");
    private static final BigDecimal POR_ANIO = BigDecimal.valueOf(5);
    private static final BigDecimal AJUSTE_MUJER = BigDecimal.valueOf(-161);
    private static final BigDecimal AJUSTE_HOMBRE = BigDecimal.valueOf(5);


    // codigo() devuelve "MIFFLIN_ST_JEOR" y nombre() el texto para mostrar

        BigDecimal base = POR_KG.multiply(pesoKg)
                .add(POR_CM.multiply(tallaCm))
                .subtract(POR_ANIO.multiply(BigDecimal.valueOf(edadAnios)));
        return base.add(sexo == Sexo.MUJER ? AJUSTE_MUJER : AJUSTE_HOMBRE);
    }
}
```

### 2.2 `CalculadoraDistribucion` · **responsabilidad única** y dominio puro

Solo suma y compara; no sabe de HTTP, JPA ni Spring. Por eso se prueba con la distribución de Ana sin base de datos (`CalculadoraDistribucionTest`).

```java
    public static Resultado calcular(
            List<Celda> celdas, Map<Short, AporteNutricional> aportePorSubgrupo, DistribucionMacros objetivo) {
        // … acumuladores de equivalentes, kcal y macronutrientes …
        for (Celda celda : celdas) {
            AporteNutricional aporte = aportePorSubgrupo.get(celda.subgrupoId());
            if (aporte == null) {
                throw new CalculoInvalidoException("Subgrupo desconocido: " + celda.subgrupoId());
            }
            BigDecimal kcal = aporte.energiaKcal().multiply(celda.equivalentes());
            equivalentes.merge(celda.subgrupoId(), celda.equivalentes(), BigDecimal::add);
            kcalSubgrupo.merge(celda.subgrupoId(), kcal, BigDecimal::add);
            kcalTiempo.merge(celda.tiempoComida(), kcal, BigDecimal::add);
            energia = energia.add(kcal);
        }
        // … se devuelve el Resultado con la adecuación de energía, proteínas, lípidos e hidratos …

    private static Adecuacion adecuacion(BigDecimal real, BigDecimal objetivo) {
        BigDecimal porcentaje = real.multiply(CIEN).divide(objetivo, ESCALA_INTERNA, RoundingMode.HALF_UP);
        boolean esAdecuada = porcentaje.compareTo(ADECUACION_MINIMA_PCT) >= 0
                && porcentaje.compareTo(ADECUACION_MAXIMA_PCT) <= 0;
        return new Adecuacion(real, objetivo, porcentaje, esAdecuada);
    }
```

### 2.3 Activación del plan con el cierre del anterior · transacción, bloqueo y restricción de la base

La operación completa corre en una transacción nueva dentro de `ReintentoPorConflicto` (la transacción cancelada por un deadlock ya no sirve, por eso el reintento va **por fuera**). `SELECT … FOR UPDATE` bloquea los planes que se cerrarán y la restricción `planes_un_vigente` de PostgreSQL protege las carreras: el servicio da el mensaje claro, la base garantiza el resultado.

```java
    @Override
    public PlanResponse activar(Long id, LocalDate desde) {
        // El reintento envuelve a la transacción: tras un deadlock la transacción ya no sirve.
        return reintento.ejecutar(() -> transaccion.execute(estado -> activarEnTransaccion(id, desde)));
    }

    private PlanResponse activarEnTransaccion(Long id, LocalDate desde) {
        PlanAlimentacion plan = buscar(id);
        // … validaciones: plantilla (422), plan ya activo (409) y sin distribución (422) …
        List<PlanAlimentacion> queRigen = planes.bloquearQueRigenDesde(
                plan.getPacienteId(), plan.getConsultorioId(), id, desde);
        for (PlanAlimentacion anterior : queRigen) {
            if (!anterior.getVigenteDesde().isBefore(desde)) {
                throw new ConflictoException("El paciente ya tiene un plan que empieza el "
                        + anterior.getVigenteDesde() + " o después; elige una fecha posterior.");
            }
            anterior.cerrar(desde.minusDays(1));
            // Primero se cierra el anterior: la restricción planes_un_vigente se revisa fila por fila al escribir.
            planes.saveAndFlush(anterior);
        }
        plan.activar(desde);
        planes.saveAndFlush(plan);
        registrar(AccionBitacora.ACTIVAR_PLAN, plan);
        return responder(plan);
    }
```

### 2.4 `DragEndEvent` del constructor de menús · separación de responsabilidades

El manejador solo decide **qué** pasó (agregar del catálogo o mover entre tiempos); la lógica vive en funciones puras de `utils/menu.js` (`agregarAlimento`, `moverAlimento`) que se prueban sin interfaz. Después, `cambiar()` aplica el cambio de forma provisional y programa el guardado a los 800 ms.

```jsx
  const alSoltar = ({ active, over }) => {
    setArrastrado(null);
    if (!over || soloLectura) return;
    const destino = String(over.id).replace('zona-', '');
    if (active.data.current.tipo === 'catalogo') {
      agregar(active.data.current.alimento, destino);
    } else {
      const { elemento } = active.data.current;
      cambiar(moverAlimento(elementos, dia, elemento.tiempo, destino, elemento.alimentoId));
    }
  };
```

### 2.5 `GeneradorPdfPlan` · **inversión de dependencias**

`PlanPdfServiceImpl` depende de la interfaz; la biblioteca de PDF (OpenHTMLtoPDF) es un detalle que se puede cambiar sin tocar el servicio que arma los datos.

```java
public interface GeneradorPdfPlan {

    /** @return los bytes de un PDF tamaño carta con márgenes de 2 cm */
    byte[] generar(PlanPdfModelo modelo);
}
```

```java
    public byte[] generar(PlanPdfModelo modelo) {
        Context contexto = new Context();
        contexto.setVariable("m", modelo);
        String html = motor.process(PLANTILLA, contexto);
        try (ByteArrayOutputStream salida = new ByteArrayOutputStream()) {
            PdfRendererBuilder constructor = new PdfRendererBuilder();
            constructor.useFastMode();
            ARCHIVOS_DE_FUENTE.forEach((peso, archivo) ->
                    constructor.useFont(() -> abrirFuente(archivo), FAMILIA_DE_FUENTE, peso, FontStyle.NORMAL, true));
            constructor.withHtmlContent(html, null);
            constructor.toStream(salida);
            constructor.run();
            return salida.toByteArray();
```

Resumen de principios aplicados en el Sprint: **S** (una clase de dominio por cálculo; servicios separados para plan, menú, gestión y PDF), **O** (`FormulaGeb`), **L** (cualquier `FuenteAlimentosExterna` o `GeneradorPdfPlan` sustituye a otro), **I** (interfaces pequeñas: puerto de fuentes, generador de PDF) y **D** (servicios que dependen de interfaces inyectadas por constructor).
