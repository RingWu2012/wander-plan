# Wander Plan Server

Java + Spring Boot RESTful API service for UniApp frontend to extract places from text, geocode via Nominatim, optimize route with VROOM, request OSRM routes, simplify geometry, and cache with Redis.

## Requirements
- Java 17 (Spring Boot 3.3 requires Java 17+)
- Maven 3.8+
- Redis
- VROOM running at `http://localhost:3000`
- OSRM running at `http://localhost:5000`

> Note: The requirement mentions Java 8, but Spring Boot 3.3 is not compatible with Java 8. The code is written in Java 8-compatible syntax, but you must run it on Java 17+. If you need Java 8, downgrade to Spring Boot 2.7.x.

## Config
Edit `src/main/resources/application.yml`:
- Redis connection
- Nominatim base URL and `accept-language`
- VROOM/OSRM base URLs
- Cache TTL and simplification tolerance

## Run
```bash
mvn spring-boot:run
```

## API
`POST /api/plan`

Request body:
```json
{
  "text": "从广州去 Paris，再到肇庆，最后回北京市朝阳区",
  "language": "fr"
}
```

Response:
```json
{
  "code": 0,
  "message": "success",
  "data": {
    "order": ["广州", "Paris", "肇庆"],
    "totalDuration": 2.5,
    "totalDistance": 250.3,
    "routes": [
      {
        "from": "广州",
        "to": "Paris",
        "distance": 80.5,
        "duration": 1.2,
        "geometry": "encoded polyline"
      }
    ]
  }
}
```

## Curl Example
```bash
curl -X POST http://localhost:8080/api/plan \
  -H 'Content-Type: application/json' \
  -d '{"text":"Guangzhou to Paris then back to Beijing"}'
```

## Swagger
- Swagger UI: `http://localhost:8080/swagger-ui.html`
- OpenAPI JSON: `http://localhost:8080/v3/api-docs`

## Notes
- Nominatim requires a valid `User-Agent` header; customize in `application.yml`.
- Routes are simplified with Douglas-Peucker (tolerance `0.001`).
- Cache keys:
  - Segment: `path:lon1_lat1:lon2_lat2` (TTL 30 days)
  - Multi: `multi_path:MD5(coords)` (TTL 7 days)
- Closed-loop routing returns a final segment from last point back to the first.
