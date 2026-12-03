package pe.upn.perudeestacion.controller;

import java.util.List;

import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import pe.upn.perudeestacion.dto.FuenteResponse;
import pe.upn.perudeestacion.repository.FuenteDatoRepository;

@RestController
@RequestMapping("/api/v1/fuentes")
@Tag(name = "Fuentes", description = "Origen de los datos cargados en la base")
public class FuenteController {

    private final FuenteDatoRepository repo;

    public FuenteController(FuenteDatoRepository repo) {
        this.repo = repo;
    }

    @GetMapping
    @Transactional(readOnly = true)
    @Operation(summary = "Lista las fuentes de temporadas, precios, El Nino e imagenes")
    public List<FuenteResponse> listar() {
        return repo.findAllByOrderByTemaAscFechaDesc().stream().map(FuenteResponse::from).toList();
    }
}
