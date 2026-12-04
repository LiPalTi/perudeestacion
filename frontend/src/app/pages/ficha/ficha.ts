import { CurrencyPipe, DatePipe } from '@angular/common';
import { Component, computed, effect, inject, input, signal, untracked } from '@angular/core';
import { RouterLink } from '@angular/router';
import { forkJoin, of } from 'rxjs';

import { ApiService } from '../../core/api.service';
import { leerProblema } from '../../core/errores';
import { Calendario, FichaAlimento, MESES, Precio } from '../../core/models';
import { SeleccionService } from '../../core/seleccion.service';
import { GraficoPrecios } from '../../shared/grafico-precios';
import { ImagenAlimento } from '../../shared/imagen-alimento';
import { Nivel } from '../../shared/nivel';

@Component({
  selector: 'app-ficha',
  imports: [RouterLink, CurrencyPipe, DatePipe, GraficoPrecios, ImagenAlimento, Nivel],
  templateUrl: './ficha.html',
})
export class Ficha {
  /** Viene de la ruta /alimentos/:id */
  readonly id = input.required<string>();

  private readonly api = inject(ApiService);
  protected readonly seleccion = inject(SeleccionService);
  protected readonly meses = MESES;
  protected readonly ficha = signal<FichaAlimento | null>(null);
  protected readonly calendario = signal<Calendario | null>(null);
  protected readonly error = signal<string | null>(null);
  /** Historial de precios usado en la grafica y departamento al que pertenece. */
  protected readonly historial = signal<Precio[]>([]);
  protected readonly departamentoPrecios = signal<string>('LIM');
  protected readonly anioPrecios = computed(() => this.historial().map((p) => p.fecha).sort().at(-1)?.substring(0, 4) ?? '');

  /** Precio mas reciente del departamento elegido; si no hay, el mas reciente de cualquier departamento. */
  /** Variedad del precio mostrado (por ejemplo "Papa Yungay"), si se registro. */
  protected readonly variedad = computed(() => {
    const f = this.precio()?.fuente ?? '';
    const m = f.match(/^(GMML|EMMSA): (.*)$/);
    return m ? m[2].replace(' (fecha inferida)', '') : null;
  });
  protected readonly tieneCalendario = computed(() => (this.calendario()?.meses ?? []).some((m) => !!m.nivel));
  protected readonly precio = computed(() => {
    const precios = this.ficha()?.preciosRecientes ?? [];
    // Precio del departamento elegido; si no tiene, el de Lima o el mas reciente.
    return precios.find((p) => p.departamento === this.seleccion.departamento())
      ?? precios.find((p) => p.departamento === 'LIM') ?? precios[0] ?? null;
  });
  protected readonly nivelActual = computed(() =>
    this.calendario()?.meses.find((m) => m.mes === this.seleccion.mes())?.nivel ?? null);

  constructor() {
    effect(() => {
      const id = Number(this.id());
      untracked(() => this.cargar(id));
    });
  }

  private cargar(id: number): void {
    this.error.set(null);
    forkJoin({
      ficha: this.api.ficha(id),
      calendario: this.api.calendario(id, this.seleccion.departamento()),
      precios: this.api.precios(id, this.seleccion.departamento()),
      preciosLima: this.seleccion.departamento() === 'LIM' ? of([] as Precio[]) : this.api.precios(id, 'LIM'),
    }).subscribe({
      next: (r) => {
        this.ficha.set(r.ficha);
        this.calendario.set(r.calendario);
        // Se usa el departamento elegido si tiene precios de al menos dos meses; si no, el mercado mayorista de Lima.
        const meses = new Set(r.precios.map((p) => p.fecha.substring(0, 7)));
        const propio = meses.size >= 2 || this.seleccion.departamento() === 'LIM';
        this.historial.set(propio ? r.precios : r.preciosLima);
        this.departamentoPrecios.set(propio ? this.seleccion.departamento() : 'LIM');
      },
      error: (e) => this.error.set(leerProblema(e).mensaje),
    });
  }
}
