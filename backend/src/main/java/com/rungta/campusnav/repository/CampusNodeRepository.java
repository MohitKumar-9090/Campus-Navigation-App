package com.rungta.campusnav.repository;

import com.rungta.campusnav.domain.CampusNodeEntity;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CampusNodeRepository extends JpaRepository<CampusNodeEntity, String> {
}
