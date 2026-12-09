package com.rungta.campusnav.service;

/** Thrown for a valid request that cannot produce a route (same endpoints, no path, ...). */
public class InvalidRouteRequestException extends RuntimeException {
    public InvalidRouteRequestException(String message) {
        super(message);
    }
}
