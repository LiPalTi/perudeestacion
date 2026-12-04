import { DecimalPipe } from '@angular/common';
import { Component, computed, input } from '@angular/core';

import { MESES, NivelTemporada, Precio } from '../core/models';

interface Barra {
  mes: number;
  nombre: string;
  nivel: NivelTemporada | null;
  precio: number | null;
  minimo: number | null;
  maximo: number | null;
  x: number;
  y: number;
  alto: number;
}

/**
 * Grafica de 12 meses: cada barra es el precio promedio del mes (variedad mas barata de cada dia)
 * y su color indica el nivel de temporada del calendario.
 */
@Component({
  selector: 'app-grafico-precios',
  imports: [DecimalPipe],
  template: `
    <div class="gp-contenedor">
    <svg [attr.viewBox]="'0 0 ' + ancho + ' ' + alto" class="grafico-precios" role="img" id="calendario"
         [attr.aria-label]="'Precio por kg y temporada de cada mes de ' + anio()">
      @for (t of marcas(); track t.valor) {
        <line [attr.x1]="margenIzq" [attr.x2]="ancho - 4" [attr.y1]="t.y" [attr.y2]="t.y" class="gp-guia" />
        <text [attr.x]="margenIzq - 6" [attr.y]="t.y + 4" text-anchor="end" class="gp-eje">{{ t.valor | number: '1.0-1' }}</text>
      }
      @for (b of barras(); track b.mes) {
        <g class="mes" [class.mes-actual]="b.mes === mesActual()">
          <title>{{ b.nombre }} {{ anio() }}: {{ b.precio === null ? 'sin precio' : 'S/ ' + (b.precio | number: '1.2-2') + ' por kg' }}{{ b.nivel ? ' · temporada ' + b.nivel.toLowerCase() : '' }}</title>
          @if (b.precio !== null) {
            <rect [attr.x]="b.x" [attr.y]="b.y" [attr.width]="anchoBarra" [attr.height]="b.alto" rx="5"
                  [class]="'gp-barra gp-' + (b.nivel ?? 'sin').toLowerCase()" />
            <text [attr.x]="b.x + anchoBarra / 2" [attr.y]="b.y - 6" text-anchor="middle" class="gp-valor">{{ b.precio | number: '1.2-2' }}</text>
          } @else {
            <rect [attr.x]="b.x" [attr.y]="base - 6" [attr.width]="anchoBarra" height="6" rx="3"
                  [class]="'gp-barra gp-vacia gp-' + (b.nivel ?? 'sin').toLowerCase()" />
            <text [attr.x]="b.x + anchoBarra / 2" [attr.y]="base - 12" text-anchor="middle" class="gp-eje">—</text>
          }
          @if (b.mes === mesActual()) {
            <rect [attr.x]="b.x - 4" [attr.y]="margenSup - 4" [attr.width]="anchoBarra + 8" [attr.height]="base - margenSup + 30"
                  rx="7" class="gp-marco" />
          }
          <text [attr.x]="b.x + anchoBarra / 2" [attr.y]="base + 18" text-anchor="middle" class="gp-mes">{{ b.nombre }}</text>
        </g>
      }
    </svg>
    </div>
    @if (resumen(); as r) {
      <p class="small mb-1 mt-2" id="resumen-precios">Mes más barato: <strong>{{ r.barato.nombre }}</strong> (S/ {{ r.barato.precio | number: '1.2-2' }})
        · más caro: <strong>{{ r.caro.nombre }}</strong> (S/ {{ r.caro.precio | number: '1.2-2' }}).</p>
    }
    <div class="d-flex flex-wrap gap-3 small texto-suave mt-1">
      <span><span class="gp-clave gp-alta"></span>Temporada alta</span>
      <span><span class="gp-clave gp-media"></span>Media</span>
      <span><span class="gp-clave gp-baja"></span>Baja</span>
      <span><span class="gp-clave gp-sin"></span>Sin calendario</span>
    </div>
  `,
})
export class GraficoPrecios {
  readonly precios = input<Precio[]>([]);
  readonly niveles = input<{ mes: number; nivel: NivelTemporada | null }[]>([]);
  readonly mesActual = input<number>(0);

  protected readonly ancho = 720;
  protected readonly alto = 250;
  protected readonly margenIzq = 40;
  protected readonly margenSup = 26;
  protected readonly base = 210;
  protected readonly anchoBarra = 38;

  /** Anio del precio mas reciente; la grafica muestra sus 12 meses. */
  readonly anio = computed(() => {
    const fechas = this.precios().map((p) => p.fecha).sort();
    return fechas.length ? Number(fechas[fechas.length - 1].substring(0, 4)) : new Date().getFullYear();
  });

  /** Precio promedio de cada mes, tomando el precio mas bajo de cada dia. */
  private readonly mensual = computed(() => {
    const porDia = new Map<string, number>();
    for (const p of this.precios()) {
      if (!p.fecha.startsWith(String(this.anio()))) continue;
      const actual = porDia.get(p.fecha);
      porDia.set(p.fecha, actual === undefined ? p.precioKg : Math.min(actual, p.precioKg));
    }
    const meses = new Map<number, number[]>();
    for (const [fecha, precio] of porDia) {
      const mes = Number(fecha.substring(5, 7));
      meses.set(mes, [...(meses.get(mes) ?? []), precio]);
    }
    return meses;
  });

  private readonly tope = computed(() => {
    let max = 0;
    for (const lista of this.mensual().values()) max = Math.max(max, lista.reduce((a, b) => a + b, 0) / lista.length);
    if (max === 0) return 1;
    const paso = max <= 2 ? 0.5 : max <= 5 ? 1 : max <= 10 ? 2 : max <= 25 ? 5 : 10;
    return Math.ceil((max * 1.1) / paso) * paso;
  });

  protected readonly marcas = computed(() => {
    const tope = this.tope();
    return [0, 0.5, 1].map((f) => ({ valor: tope * f, y: this.base - (this.base - this.margenSup) * f }));
  });

  protected readonly resumen = computed(() => {
    const con = this.barras().filter((b) => b.precio !== null) as (Barra & { precio: number })[];
    if (con.length < 2) return null;
    const orden = [...con].sort((a, b) => a.precio - b.precio);
    return { barato: orden[0], caro: orden[orden.length - 1] };
  });

  protected readonly barras = computed<Barra[]>(() => {
    const paso = (this.ancho - this.margenIzq - 8) / 12;
    return Array.from({ length: 12 }, (_, i) => {
      const mes = i + 1;
      const lista = this.mensual().get(mes);
      const precio = lista ? lista.reduce((a, b) => a + b, 0) / lista.length : null;
      const alto = precio === null ? 0 : Math.max(4, ((this.base - this.margenSup) * precio) / this.tope());
      return {
        mes,
        nombre: MESES[i].substring(0, 3),
        nivel: this.niveles().find((n) => n.mes === mes)?.nivel ?? null,
        precio,
        minimo: lista ? Math.min(...lista) : null,
        maximo: lista ? Math.max(...lista) : null,
        x: this.margenIzq + i * paso + (paso - this.anchoBarra) / 2,
        y: this.base - alto,
        alto,
      };
    });
  });
}
