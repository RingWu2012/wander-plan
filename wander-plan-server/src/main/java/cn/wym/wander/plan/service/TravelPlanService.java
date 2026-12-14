package cn.wym.wander.plan.service;

import cn.wym.wander.plan.dto.PageResult;
import cn.wym.wander.plan.dto.PlanResponse;
import cn.wym.wander.plan.dto.RouteSegment;
import cn.wym.wander.plan.dto.SavePlanRequest;
import cn.wym.wander.plan.dto.TravelPlanVO;
import cn.wym.wander.plan.entity.TravelPlan;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.mapper.TravelPlanMapper;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.github.pagehelper.PageHelper;
import com.github.pagehelper.PageInfo;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class TravelPlanService {

    private final TravelPlanMapper travelPlanMapper;
    private final ObjectMapper objectMapper;

    @Transactional(rollbackFor = Exception.class)
    public Long savePlan(SavePlanRequest request) {
        TravelPlan plan = new TravelPlan();
        plan.setPlanName(request.getPlanName());
        plan.setOriginalText(request.getOriginalText());
        
        PlanResponse planResponse = request.getPlanResponse();
        try {
            // 保存地点顺序为JSON字符串
            plan.setPlacesOrder(objectMapper.writeValueAsString(planResponse.getOrder()));
            // 保存路线数据为JSON字符串
            plan.setRouteData(objectMapper.writeValueAsString(planResponse.getRoutes()));
        } catch (JsonProcessingException e) {
            log.error("Failed to serialize plan data", e);
            throw new BusinessException(500, "Failed to save plan data");
        }
        
        plan.setTotalDistance(planResponse.getTotalDistance());
        plan.setTotalDuration(planResponse.getTotalDuration());
        plan.setCreateTime(LocalDateTime.now());
        plan.setUpdateTime(LocalDateTime.now());
        
        int result = travelPlanMapper.insert(plan);
        if (result <= 0) {
            throw new BusinessException(500, "Failed to save travel plan");
        }
        
        log.info("Travel plan saved successfully, id: {}, name: {}", plan.getId(), plan.getPlanName());
        return plan.getId();
    }

    public PageResult<TravelPlanVO> getPlans(Integer pageNum, Integer pageSize) {
        if (pageNum == null || pageNum < 1) {
            pageNum = 1;
        }
        if (pageSize == null || pageSize < 1) {
            pageSize = 10;
        }
        
        PageHelper.startPage(pageNum, pageSize);
        List<TravelPlan> plans = travelPlanMapper.selectList();
        PageInfo<TravelPlan> pageInfo = new PageInfo<>(plans);
        
        List<TravelPlanVO> voList = plans.stream()
                .map(this::convertToVO)
                .collect(Collectors.toList());
        
        return new PageResult<>(
                pageInfo.getTotal(),
                pageInfo.getPageNum(),
                pageInfo.getPageSize(),
                voList
        );
    }

    public TravelPlanVO getPlanById(Long id) {
        TravelPlan plan = travelPlanMapper.selectById(id);
        if (plan == null) {
            throw new BusinessException(404, "Travel plan not found");
        }
        return convertToVO(plan);
    }

    @Transactional(rollbackFor = Exception.class)
    public void deletePlan(Long id) {
        TravelPlan plan = travelPlanMapper.selectById(id);
        if (plan == null) {
            throw new BusinessException(404, "Travel plan not found");
        }
        
        int result = travelPlanMapper.deleteById(id);
        if (result <= 0) {
            throw new BusinessException(500, "Failed to delete travel plan");
        }
        
        log.info("Travel plan deleted successfully, id: {}", id);
    }

    private TravelPlanVO convertToVO(TravelPlan plan) {
        TravelPlanVO vo = new TravelPlanVO();
        vo.setId(plan.getId());
        vo.setPlanName(plan.getPlanName());
        vo.setOriginalText(plan.getOriginalText());
        vo.setTotalDistance(plan.getTotalDistance());
        vo.setTotalDuration(plan.getTotalDuration());
        vo.setCreateTime(plan.getCreateTime());
        vo.setUpdateTime(plan.getUpdateTime());
        
        try {
            // 反序列化地点顺序
            if (plan.getPlacesOrder() != null) {
                List<String> placesOrder = objectMapper.readValue(
                        plan.getPlacesOrder(),
                        new TypeReference<List<String>>() {}
                );
                vo.setPlacesOrder(placesOrder);
            }
            
            // 反序列化路线数据
            if (plan.getRouteData() != null) {
                vo.setRoutes(objectMapper.readValue(
                        plan.getRouteData(),
                        new TypeReference<List<RouteSegment>>() {}
                ));
            }
        } catch (JsonProcessingException e) {
            log.error("Failed to deserialize plan data for id: {}", plan.getId(), e);
            throw new BusinessException(500, "Failed to load plan data");
        }
        
        return vo;
    }
}
