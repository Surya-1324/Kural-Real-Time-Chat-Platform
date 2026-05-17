package com.kural.repository;

import com.kural.entity.ChatRoom;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;
import java.util.List;
import java.util.Optional;

@Repository
public interface ChatRoomRepository extends JpaRepository<ChatRoom, Long> {

    @Query("SELECT r FROM ChatRoom r JOIN r.members m WHERE m.id = :userId ORDER BY r.createdAt DESC")
    List<ChatRoom> findRoomsByUserId(Long userId);

    @Query("SELECT r FROM ChatRoom r JOIN r.members m1 JOIN r.members m2 " +
           "WHERE r.roomType = 'DIRECT' AND m1.id = :userId1 AND m2.id = :userId2")
    Optional<ChatRoom> findDirectRoom(Long userId1, Long userId2);

    @Query("SELECT COUNT(m) FROM ChatRoom r JOIN r.members m WHERE r.id = :roomId AND m.id = :userId")
    long isMember(Long roomId, Long userId);
}
