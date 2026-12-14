package cn.wym.wander.plan.mapper;

import cn.wym.wander.plan.entity.ClassicPlan;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import java.util.List;

@Mapper
public interface ClassicPlanMapper {

    /** Count all classic plans. */
    long count();

    /** Return one page of classic plans ordered by created_at DESC. */
    List<ClassicPlan> selectPage(@Param("offset") int offset, @Param("limit") int limit);

    /** Find a single classic plan by its string id. */
    ClassicPlan selectById(@Param("id") String id);

    /** Search classic plans by fuzzy keywords across title/description/plan JSON. */
    List<ClassicPlan> searchByKeywords(@Param("keywords") List<String> keywords,
                                       @Param("limit") int limit);

    /** Count classic plans by fuzzy keywords across title/description/plan JSON. */
    long countSearchByKeywords(@Param("keywords") List<String> keywords);

    /** Return one page of classic plans by fuzzy keywords across title/description/plan JSON. */
    List<ClassicPlan> searchPageByKeywords(@Param("keywords") List<String> keywords,
                                           @Param("offset") int offset,
                                           @Param("limit") int limit);

    /** Insert a new classic plan (used for admin/seed operations). */
    int insert(ClassicPlan plan);
}
