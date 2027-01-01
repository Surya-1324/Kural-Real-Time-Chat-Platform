package com.kural.repository;

import com.kural.entity.Message;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;
import java.time.LocalDateTime;
import java.util.List;

@Repository
public interface MessageRepository extends JpaRepository<Message, Long> {

    Page<Message> findByRoomIdOrderByCreatedAtDesc(Long roomId, Pageable pageable);

    @Query("SELECT m FROM Message m WHERE m.room.id = :roomId AND m.id < :beforeId ORDER BY m.createdAt DESC")
    Page<Message> findByRoomIdBeforeIdOrderByCreatedAtDesc(Long roomId, Long beforeId, Pageable pageable);

    @Modifying
    @Query("UPDATE Message m SET m.status = 'READ' WHERE m.room.id = :roomId AND m.sender.id != :userId AND m.status != 'READ'")
    void markRoomMessagesAsRead(Long roomId, Long userId);

    @Modifying
    @Query("DELETE FROM Message m WHERE m.expiresAt IS NOT NULL AND m.expiresAt < :now")
    void deleteByExpiresAtBefore(LocalDateTime now);
}
