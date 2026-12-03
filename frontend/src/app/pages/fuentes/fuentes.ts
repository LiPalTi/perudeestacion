import { DatePipe } from '@angular/common';
import { Component, OnInit, computed, inject, signal } from '@angular/core';

import { ApiService } from '../../core/api.service';
import { leerProblema } from '../../core/errores';
import { Fuente } from '../../core/models';

/** Lista las fuentes oficiales de las que provienen los datos (GET /fuentes), agrupadas por tema. */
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

  protected readonly grupos = computed(() => {
    const mapa = new Map<string, Fuente[]>();
    for (const f of this.fuentes()) mapa.set(f.tema, [...(mapa.get(f.tema) ?? []), f]);
    return [...mapa.entries()].map(([tema, lista]) => ({ tema, lista }));
  });

  ngOnInit(): void {
    this.api.fuentes().subscribe({
      next: (f) => { this.fuentes.set(f); this.cargando.set(false); },
      error: (e) => { this.error.set(leerProblema(e).mensaje); this.cargando.set(false); },
    });
  }
}
