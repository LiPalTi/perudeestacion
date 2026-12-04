import { DatePipe } from '@angular/common';
import { Component, OnInit, computed, inject, signal } from '@angular/core';

import { ApiService } from '../../core/api.service';
import { leerProblema } from '../../core/errores';
import { Fuente } from '../../core/models';

/** Preguntas frecuentes sobre los datos y lista de fuentes (GET /fuentes), agrupadas por tema. */
@Component({
  selector: 'app-fuentes',
  imports: [DatePipe],
  templateUrl: './fuentes.html',
})
export class Fuentes implements OnInit {
  private readonly api = inject(ApiService);
  protected readonly fuentes = signal<Fuente[]>([]);
  protected readonly cargando = signal(true);
  protected readonly error = signal<string | null>(null);
  /** Pregunta abierta en el acordeon (solo una a la vez). */
  protected readonly abierta = signal<number | null>(1);

  protected readonly preguntas = [
    { id: 1, pregunta: '¿De dónde salen los precios?',
      respuesta: 'Del Gran Mercado Mayorista de Lima. EMMSA, la empresa municipal que lo administra, publica cada día el precio por kilogramo de los productos que ingresan. La aplicación descarga esos precios cada viernes de forma automática; los meses anteriores provienen de las publicaciones de precios del mismo mercado.' },
    { id: 2, pregunta: '¿Qué significa el precio "desde"?',
      respuesta: 'EMMSA publica un precio mínimo, uno máximo y uno promedio por cada variedad. La aplicación guarda el promedio de cada variedad y, en la tarjeta, muestra el de la variedad más barata del día más reciente. Por eso dice "desde": hay variedades del mismo alimento que cuestan más.' },
    { id: 3, pregunta: '¿Qué muestra la gráfica de la ficha?',
      respuesta: 'Cada barra es el promedio del mes, tomando cada día el precio de la variedad más barata. El color de la barra es el nivel de temporada en el departamento elegido. Un mes sin barra no tiene precios registrados.' },
    { id: 4, pregunta: '¿Por qué en mi mercado el precio es más alto?',
      respuesta: 'Son precios mayoristas, es decir, de venta por volumen en el mercado de Lima. El precio al consumidor suma el transporte, las mermas y el margen de cada comerciante, por lo que suele ser mayor.' },
    { id: 5, pregunta: '¿Cómo se define si un alimento está en temporada?',
      respuesta: 'Cuando hay un calendario oficial de cosecha o de pesca, los meses de cosecha son temporada alta, el mes anterior y el posterior son media y el resto del año es baja. En Lima, para los alimentos sin calendario, se compara el precio de cada mes con el promedio del año: un mes al menos 8 % más barato es temporada alta y uno al menos 8 % más caro es baja.' },
    { id: 6, pregunta: '¿Hay precios de otros departamentos?',
      respuesta: 'Por ahora los precios completos son del mercado mayorista de Lima. En los demás departamentos se muestra su calendario de temporada y, como referencia, los precios de Lima, con la fecha hasta la que están actualizados.' },
  ];

  protected readonly grupos = computed(() => {
    const mapa = new Map<string, Fuente[]>();
    for (const f of this.fuentes()) mapa.set(f.tema, [...(mapa.get(f.tema) ?? []), f]);
    const nombres: Record<string, string> = { 'El Nino': 'El Niño', Imagenes: 'Imágenes' };
    return [...mapa.entries()].map(([tema, lista]) => ({ tema: nombres[tema] ?? tema, lista }));
  });

  ngOnInit(): void {
    this.api.fuentes().subscribe({
      next: (f) => { this.fuentes.set(f); this.cargando.set(false); },
      error: (e) => { this.error.set(leerProblema(e).mensaje); this.cargando.set(false); },
    });
  }
}
