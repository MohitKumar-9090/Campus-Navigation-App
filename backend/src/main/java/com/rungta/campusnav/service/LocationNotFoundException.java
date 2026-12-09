package com.rungta.campusnav.service;

/** Thrown when a search text does not match any campus location. */
public class LocationNotFoundException extends RuntimeException {
    public LocationNotFoundException(String message) {
        super(message);
    }
}
