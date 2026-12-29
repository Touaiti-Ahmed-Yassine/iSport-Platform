package com.isport.backend.repository;

import com.isport.backend.entity.Event;
import com.isport.backend.entity.EventStatus;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.Optional;

@Repository
public interface EventRepository extends JpaRepository<Event, Long> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select e from Event e where e.id = :id")
    Optional<Event> findByIdForUpdate(@Param("id") Long id);

    @Query("""
            select e from Event e
            where e.date > :today
               or (e.date = :today and e.heure >= :now)
            order by e.date asc, e.heure asc
            """)
    List<Event> findUpcoming(
            @Param("today") LocalDate today,
            @Param("now") LocalTime now
    );

    List<Event> findByCreator_IdOrderByDateDescHeureDesc(Long creatorId);

    @Query("""
            select count(e)
            from Event e
            where e.creator.id = :userId
            """)
    long countCreatedByUser(@Param("userId") Long userId);

    @Query("""
            select count(distinct e.id)
            from Event e
            join e.participants p
            where p.id = :userId
            """)
    long countJoinedByUser(@Param("userId") Long userId);

    @Query("""
            select count(distinct e.id)
            from Event e
            join e.participants p
            where p.id = :userId
              and (e.date > :today
                   or (e.date = :today and e.heure >= :now))
              and e.status in (
                  com.isport.backend.entity.EventStatus.OUVERT,
                  com.isport.backend.entity.EventStatus.COMPLET
              )
            """)
    long countUpcomingJoinedByUser(
            @Param("userId") Long userId,
            @Param("today") LocalDate today,
            @Param("now") LocalTime now
    );

    @Query("""
            select count(distinct e.id)
            from Event e
            join e.participants p
            where p.id = :userId
              and e.status = com.isport.backend.entity.EventStatus.TERMINE
            """)
    long countCompletedJoinedByUser(@Param("userId") Long userId);

    // Admin dashboard statistics

    long countByStatus(EventStatus status);

    @Query("""
            select count(e)
            from Event e
            where e.date >= :today
              and e.status in (
                  com.isport.backend.entity.EventStatus.OUVERT,
                  com.isport.backend.entity.EventStatus.COMPLET
              )
            """)
    long countUpcomingActiveEvents(@Param("today") LocalDate today);
}