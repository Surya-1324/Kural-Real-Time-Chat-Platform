package com.kural.service;

import com.kural.entity.ChatRoom;
import com.kural.entity.User;
import com.kural.repository.ChatRoomRepository;
import com.kural.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class ChatRoomService {

    private final ChatRoomRepository chatRoomRepository;
    private final UserRepository userRepository;

    @Transactional
    public ChatRoom getOrCreateDirectRoom(Long userId1, Long userId2) {
        return chatRoomRepository.findDirectRoom(userId1, userId2)
                .orElseGet(() -> {
                    User user1 = userRepository.findById(userId1).orElseThrow();
                    User user2 = userRepository.findById(userId2).orElseThrow();

                    ChatRoom room = ChatRoom.builder()
                            .roomType(ChatRoom.RoomType.DIRECT)
                            .createdBy(userId1)
                            .members(new HashSet<>(Set.of(user1, user2)))
                            .build();

                    return chatRoomRepository.save(room);
                });
    }

    @Transactional
    public ChatRoom createGroupRoom(Long creatorId, String roomName, List<Long> memberIds) {
        User creator = userRepository.findById(creatorId).orElseThrow();
        Set<User> members = new HashSet<>(userRepository.findAllById(memberIds));
        members.add(creator);

        ChatRoom room = ChatRoom.builder()
                .roomType(ChatRoom.RoomType.GROUP)
                .roomName(roomName)
                .createdBy(creatorId)
                .members(members)
                .build();

        return chatRoomRepository.save(room);
    }

    public List<ChatRoom> getUserRooms(Long userId) {
        return chatRoomRepository.findRoomsByUserId(userId);
    }

    @Transactional
    public void addMember(Long roomId, Long userId) {
        ChatRoom room = chatRoomRepository.findById(roomId).orElseThrow();
        User user     = userRepository.findById(userId).orElseThrow();
        room.getMembers().add(user);
        chatRoomRepository.save(room);
    }
}
