package cn.wym.wander.plan.mapper;

import cn.wym.wander.plan.entity.ClassicPlanAlias;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import java.util.List;

@Mapper
public interface ClassicPlanAliasMapper {
    long count(@Param("keyword") String keyword);

    List<ClassicPlanAlias> selectPage(@Param("keyword") String keyword,
                                      @Param("offset") int offset,
                                      @Param("limit") int limit);

    List<ClassicPlanAlias> selectAllEnabled();

    ClassicPlanAlias selectById(@Param("id") Long id);

    ClassicPlanAlias selectByNormalizedAlias(@Param("normalizedAlias") String normalizedAlias);

    int insert(ClassicPlanAlias alias);

    int update(ClassicPlanAlias alias);

    int deleteById(@Param("id") Long id);
}
