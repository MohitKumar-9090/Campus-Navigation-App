package com.rungta.campusnav;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * Entry point of the R1 Campus Navigation REST API.
 *
 * <p>The application keeps its routing graph in memory (custom DSA classes) and mirrors the
 * nodes/edges into MySQL through Spring Data JPA so the campus data can be edited later.</p>
 */
@SpringBootApplication
public class CampusNavigationApplication {

    public static void main(String[] args) {
        SpringApplication.run(CampusNavigationApplication.class, args);
    }
}
