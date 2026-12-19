package com.isport.backend.repository;

import com.isport.backend.entity.Message;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MessageRepository extends JpaRepository<Message, Long> {
    // US-20 ajoutera ici la récupération paginée/ordonnée par event_id
}