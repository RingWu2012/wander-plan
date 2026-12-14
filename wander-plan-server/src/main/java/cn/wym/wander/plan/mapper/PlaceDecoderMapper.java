package cn.wym.wander.plan.mapper;

import cn.wym.wander.plan.entity.PlaceDecoder;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import java.util.List;

@Mapper
public interface PlaceDecoderMapper {
    
    /**
     * 根据地点名称查询坐标（支持name, name_en, name_zh字段）
     */
    List<PlaceDecoder> findByName(@Param("name") String name);
    
    /**
     * 根据中文名称查询
     */
    PlaceDecoder findByNameZh(@Param("nameZh") String nameZh);
    
    /**
     * 根据英文名称查询
     */
    PlaceDecoder findByNameEn(@Param("nameEn") String nameEn);
    
    /**
     * 模糊查询地点
     */
    List<PlaceDecoder> searchByName(@Param("keyword") String keyword);
}
