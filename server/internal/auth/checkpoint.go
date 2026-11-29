package auth

import (
	"bytes"
	"encoding/json"
)

// A single atomic roster replacement commits durable economy and world changes together.
func (s *Service) WorldCheckpoint() []byte {
	s.mu.Lock()
	defer s.mu.Unlock()
	return append([]byte(nil), s.world...)
}
func (s *Service) SaveWorld(data []byte) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if !json.Valid(data) {
		return ErrInvalid
	}
	if bytes.Equal(s.world, data) {
		return nil
	}
	previous := s.world
	s.world = append([]byte(nil), data...)
	if err := s.writeRosters(s.characters); err != nil {
		s.world = previous
		return err
	}
	return nil
}
