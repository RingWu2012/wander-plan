package cn.wym.wander.plan.entity;

import lombok.Data;

@Data
public class PlaceDecoder {
    private Long osmId;
    private Double lon;
    private Double lat;
    private String name;
    private String nameEn;
    private String nameZh;
    private String place;
    private String amenity;
    private String tourism;
    private String shop;
    private String highway;
    private Integer adminLevel;
}
