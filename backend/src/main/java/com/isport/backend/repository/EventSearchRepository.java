package com.isport.backend.repository;

import com.isport.backend.entity.Event;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.repository.Repository;

/**
 * US-14 à US-18 : accès en lecture filtrée et paginée aux événements.
 *
 * Interface séparée d'EventRepository pour ne pas modifier un fichier partagé
 * (EventRepository est aussi modifié par US-11). Spring Data autorise
 * plusieurs repositories pour la même entité.
 */
public interface EventSearchRepository extends Repository<Event, Long>, JpaSpecificationExecutor<Event> {
}
