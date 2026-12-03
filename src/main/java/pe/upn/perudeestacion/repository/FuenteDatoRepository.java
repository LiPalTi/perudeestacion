package pe.upn.perudeestacion.repository;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;

import pe.upn.perudeestacion.entity.FuenteDato;

public interface FuenteDatoRepository extends JpaRepository<FuenteDato, Long> {
    List<FuenteDato> findAllByOrderByTemaAscFechaDesc();
}
