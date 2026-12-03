package pe.upn.perudeestacion.dto;

import java.time.LocalDate;

import pe.upn.perudeestacion.entity.FuenteDato;

public record FuenteResponse(Long id, String tema, String institucion, String titulo, String url, LocalDate fecha, String uso) {
    public static FuenteResponse from(FuenteDato f) {
        return new FuenteResponse(f.getId(), f.getTema(), f.getInstitucion(), f.getTitulo(), f.getUrl(), f.getFecha(), f.getUso());
    }
}
