package pe.upn.perudeestacion.entity;

import jakarta.persistence.*;
import java.time.LocalDate;

/** Fuente oficial o periodistica de la que provienen los datos cargados (db/04_fuentes.sql). */
@Entity
@Table(name = "fuente_dato")
public class FuenteDato {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "tema", nullable = false, length = 40)
    private String tema;

    @Column(name = "institucion", nullable = false, length = 120)
    private String institucion;

    @Column(name = "titulo", nullable = false, length = 250)
    private String titulo;

    @Column(name = "url", nullable = false, length = 400)
    private String url;

    @Column(name = "fecha")
    private LocalDate fecha;

    @Column(name = "uso", nullable = false, length = 300)
    private String uso;

    public Long getId() { return id; }
    public String getTema() { return tema; }
    public String getInstitucion() { return institucion; }
    public String getTitulo() { return titulo; }
    public String getUrl() { return url; }
    public LocalDate getFecha() { return fecha; }
    public String getUso() { return uso; }
}
