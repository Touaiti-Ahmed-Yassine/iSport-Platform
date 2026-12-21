package com.isport.backend.repository;

import com.isport.backend.entity.Message;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface MessageRepository extends JpaRepository<Message, Long> {
     List<Message> findByEventIdOrderByCreatedAtAsc(Long eventId);

     boolean existsByEventId(Long eventId);
}