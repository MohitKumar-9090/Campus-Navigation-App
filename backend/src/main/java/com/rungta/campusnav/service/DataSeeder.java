package com.rungta.campusnav.service;

import com.rungta.campusnav.dsa.CampusEdge;
import com.rungta.campusnav.dsa.CampusNode;
import com.rungta.campusnav.domain.CampusEdgeEntity;
import com.rungta.campusnav.domain.CampusNodeEntity;
import com.rungta.campusnav.repository.CampusEdgeRepository;
import com.rungta.campusnav.repository.CampusNodeRepository;
import com.rungta.campusnav.seed.CampusSeedData;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * Seeds the MySQL tables from {@link CampusSeedData} at start-up.
 *
 * <p>The routing graph itself is built in {@link NavigationService} and does not depend on the
 * database, so the API still answers if the persistence step fails (it only logs a warning).</p>
 */
@Component
public class DataSeeder implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(DataSeeder.class);

    private final CampusNodeRepository nodeRepository;
    private final CampusEdgeRepository edgeRepository;

    @Value("${app.seed.reset-on-startup:true}")
    private boolean resetOnStartup;

    public DataSeeder(CampusNodeRepository nodeRepository, CampusEdgeRepository edgeRepository) {
        this.nodeRepository = nodeRepository;
        this.edgeRepository = edgeRepository;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        try {
            if (resetOnStartup) {
                edgeRepository.deleteAllInBatch();
                nodeRepository.deleteAllInBatch();
            }
            if (nodeRepository.count() > 0) {
                log.info("Campus tables already contain data - seed skipped.");
                return;
            }

            for (CampusNode node : CampusSeedData.nodes()) {
                nodeRepository.save(new CampusNodeEntity(node.getId(), node.getName(), node.getCategory(),
                        node.getX(), node.getY(), node.getZ(), node.getFloor(), node.getDescription()));
            }
            for (CampusEdge edge : CampusSeedData.edges()) {
                edgeRepository.save(new CampusEdgeEntity(edge.getSourceId(), edge.getDestinationId(),
                        edge.getDistanceMeters(), edge.getPathType(), edge.isAccessible()));
            }

            log.info("Seeded {} campus locations and {} walkable paths.",
                    nodeRepository.count(), edgeRepository.count());
        } catch (RuntimeException ex) {
            // Do not stop the API: the in-memory graph is already available for navigation.
            log.warn("Database seeding skipped ({}). Routing still works from the in-memory graph.",
                    ex.getMessage());
        }
    }
}
