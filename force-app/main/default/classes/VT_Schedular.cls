/**
* @File Name : VT_Schedular.cls
* @Description :
* @Author : Vikas Gupta
* @Last Modified By :
* @Last Modified On : February 10, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | February 10, 2025 |   | Initial Version
**/

public with sharing class VT_Schedular {

	public class VT_SchedularException extends Exception {}

	@AuraEnabled(cacheable=true)
	public static TerritoryInfo getTerritoryInfo(Integer monthCount, String category, Boolean accessServiceTerritory, String language){
		List<ServiceTerritoryWorkType> territoryList = new List<ServiceTerritoryWorkType>();
		List<WorkTypeGroupMember> wtg = new List<WorkTypeGroupMember>();

		// Field-Level Security: Add FLS checks for custom fields in ServiceTerritoryWorkType, WorkTypeGroup
		String[] serviceTerritoryWorkTypeFields = new String[]{'WorkTypeId', 'WorkType.Name', 'ServiceTerritoryId', 'ServiceTerritory.Name', 'ServiceTerritory.Country' ,'ServiceTerritory.OperatingHours.Name', 'ServiceTerritory.OperatingHours.TimeZone'};
		String[] workTypeGroupMemberFields = new String[]{'Id', 'WorkType.Name', 'WorkTypeId', 'WorkTypeGroupId', 'WorkTypeGroup.Name'};

		// Object-Level Security: Add OLS checks for ServiceTerritoryWorkType, WorkTypeGroup
		if (!Schema.sObjectType.ServiceTerritoryWorkType.isAccessible()) {
		 	throw new VT_SchedularException('You do not have access to ServiceTerritoryWorkType object.');
		}

		if (!Schema.sObjectType.WorkTypeGroupMember.isAccessible()) {
		 	throw new VT_SchedularException('You do not have access to WorkTypeGroupMember object.');
		}

		if(accessServiceTerritory){
			territoryList = [SELECT Id, WorkTypeId, WorkType.Name, ServiceTerritoryId, ServiceTerritory.Name, ServiceTerritory.Country, ServiceTerritory.OperatingHours.Name, toLabel(ServiceTerritory.OperatingHours.TimeZone), ServiceTerritory.OperatingHoursId FROM ServiceTerritoryWorkType WHERE ServiceTerritory.Name  LIKE  :category];
		}else{
			territoryList = [SELECT Id, WorkTypeId, WorkType.Name, ServiceTerritoryId, ServiceTerritory.Name, ServiceTerritory.Country, ServiceTerritory.OperatingHours.Name, toLabel(ServiceTerritory.OperatingHours.TimeZone), ServiceTerritory.OperatingHoursId FROM ServiceTerritoryWorkType WHERE WorkType.Name LIKE  :category ];
		}
		if(language ==null){
			wtg = [SELECT ID, WorkType.Name , WorkTypeId, WorkTypeGroupId , WorkTypeGroup.Name FROM WorkTypeGroupMember WHERE WorkTypeId = :territoryList[0].WorkTypeId AND WorkTypeGroup.IsActive = true ];
		}else{
			wtg = [SELECT ID, WorkType.Name , WorkTypeId, WorkTypeGroupId , WorkTypeGroup.Name FROM WorkTypeGroupMember WHERE WorkType.Name LIKE :territoryList[0].WorkType.Name AND WorkTypeGroup.IsActive = true AND WorkTypeGroup.Name LIKE :language ];
		}
		system.debug('wtg'+wtg);
		TerritoryInfo info = new TerritoryInfo();
		info.territory = (!territoryList.isEmpty() ? territoryList[0] : null);
		info.selectedTimezone = (!territoryList.isEmpty() ? territoryList[0].ServiceTerritory.OperatingHours.TimeZone : 'GMT');
		info.workTypeGroup = (!wtg.isEmpty()? wtg[0].WorkTypeGroup : null);
		info.dateList = getDateList(info.selectedTimezone , monthCount, FALSE, FALSE);
		return info;
	}

	@AuraEnabled
	public static List<List<TimeMap>> getDateList(String selectedTimezone, Integer monthCount, Boolean deviceIsPhone, Boolean istablet){
		List<List<TimeMap>> weekList = new List<List<TimeMap>>();
		DateTime currentDate = DateTime.now();
		DateTime localDate =DateTime.newInstance(Date.Today(), Time.newInstance(0, 0, 0, 0));
		DateTime twoMonthsLater = localDate.addMonths(monthCount);
		List<TimeMap> dateList = new List<TimeMap>();
		if (!deviceIsPhone) {
			Integer daysInWeek = isTablet ? 4 : 7; 
			while (localDate <= twoMonthsLater) {
				TimeMap tm = new TimeMap();
				tm.dateRec = localDate.format('yyyy-MM-dd\'T\'HH:mm:ssZ', selectedTimezone);
				tm.dateRecVisible = localDate.format('EEE MMM, dd yyyy', selectedTimezone);
				dateList.add(tm);
				if (dateList.size() == daysInWeek) {
					DateTime lastdayofWeek = localDate.addHours(22).addMinutes(59).addSeconds(59);
					TimeMap tm1 = new TimeMap();
					tm1.dateRec = lastdayofWeek.format('yyyy-MM-dd\'T\'HH:mm:ssZ', selectedTimezone);
					tm1.dateRecVisible = lastdayofWeek.format('EEE MMM, dd yyyy', selectedTimezone);
					dateList[daysInWeek - 1] = tm1;
					weekList.add(dateList);
					dateList = new List<TimeMap>();
				}
				localDate = localDate.addDays(1);
			}
			if (dateList.size() > 0) {
				weekList.add(dateList);
			}
			Integer totalWeekLength = weekList.size();
			if (weekList[totalWeekLength - 1].size() < daysInWeek) {
				Integer extraDays = daysInWeek - (weekList[totalWeekLength - 1].size());
				Integer i = 1;
				List<TimeMap> extraDaysWithWeek = weekList[totalWeekLength - 1];
				while (i <= extraDays) {
					DateTime newDate = twoMonthsLater.addDays(i);
					TimeMap tm1 = new TimeMap();
					tm1.dateRec = newDate.format('yyyy-MM-dd\'T\'HH:mm:ssZ', selectedTimezone);
					tm1.dateRecVisible = newDate.format('EEE MMM, dd yyyy', selectedTimezone);
					extraDaysWithWeek.add(tm1);
					i++;
				}
				if (extraDaysWithWeek.size() == daysInWeek) {
					weekList[totalWeekLength - 1] = extraDaysWithWeek;
				}
			}
		}
		
		TimeMap currentTm = new TimeMap();
		currentTm.dateRec = currentDate.format('yyyy-MM-dd\'T\'HH:mm:ssZ', selectedTimezone);
		currentTm.dateRecVisible = currentDate.format('EEE MMM, dd yyyy', selectedTimezone);
		weekList[0][0] = currentTm;
		return weekList;
	}

	@AuraEnabled
	public static List<SlotsWithDate>  getSlotList(String territoryId, String workTypeGroupId, String dateSlotsFromUI, String selectedTimezone){
		List<TimeMap> dateSlots = (List<TimeMap>) JSON.deserialize(dateSlotsFromUI, List<TimeMap>.class);
		AppointmentSchedulingPolicy schedulingPolicy = [SELECT ID,DeveloperName FROM AppointmentSchedulingPolicy ORDER BY CreatedDate DESC LIMIT 1];
		TimeZone tz = Timezone.getTimeZone(selectedTimezone);
		lxscheduler.GetAppointmentCandidatesInput input = new lxscheduler.GetAppointmentCandidatesInputBuilder()
			.setWorkTypeGroupId(workTypeGroupId)
			.setTerritoryIds(new List<String>{territoryId})
			.setStartTime(dateSlots[0].dateRec)
			.setEndTime((dateSlots.size() == 7 ? dateSlots[6].dateRec : dateSlots.size() == 4 ? dateSlots[3].dateRec : dateSlots[1].dateRec))
			.setSchedulingPolicyId(schedulingPolicy.Id)
			.setApiVersion(Double.valueOf('58.0'))
			.build();
		String response =  lxscheduler.SchedulerResources.getAppointmentCandidates(input);
		List<SlotWrapper> slotWrap = (List<SlotWrapper>)System.JSON.deserialize(response, List<SlotWrapper>.class);
		List<Object> slotWrapObject = (List<Object>)System.JSON.deserializeUntyped(response);
		Map<String, Map<String, PicklistData>> dateSlotMap = new Map<String, Map<String, PicklistData>>();
		Integer count = 0;
		for(SlotWrapper slot : slotWrap){
			String currentDate = (slot.startTime).format('yyyy-MM-dd', selectedTimezone) ;
			Map<String, PicklistData> slotList = new Map<String, PicklistData>();
			if(dateSlotMap.containsKey(currentDate))slotList = dateSlotMap.get(currentDate);
			PicklistData slotOption = new PicklistData();
			slotOption.label= ((slot.startTime).format('hh:mm', selectedTimezone) +'-'+(slot.endTime).format('hh:mm a',selectedTimezone));
			slotOption.value= JSON.serialize(slotWrapObject[count]);
			slotOption.startTime = slot.startTime;
			if(slotList.containsKey(slotOption.label)){
				String slotOptionVal = slotList.get(slotOption.label).value;
				SlotWrapper slotWrapOld = (SlotWrapper)System.JSON.deserialize(slotOptionVal, SlotWrapper.class);
				SlotWrapper slotWrapNew = (SlotWrapper)System.JSON.deserialize(slotOption.value, SlotWrapper.class);
				(slotWrapOld.resources).addAll(slotWrapNew.resources);
				slotOption.value= JSON.serialize(slotWrapOld);
			}
			slotList.put(slotOption.label, slotOption);
			dateSlotMap.put(currentDate,slotList);
			count++;
		}
		List<SlotsWithDate> slotList = new List<SlotsWithDate>();
		Boolean isSlotAvailable = false;
		for(TimeMap timeVal : dateSlots){
			SlotsWithDate dtSlot = new SlotsWithDate();
			String dt = timeVal.dateRec;
			String visibleDate = timeVal.dateRecVisible;
			dtSlot.dateRec = visibleDate.substring(0,(visibleDate.length()-5));
			String currentDate = dt.substringBefore('T');
			if(dateSlotMap.containskey(currentDate)){
				List<PicklistData> slots = dateSlotMap.get(currentDate).values();
				slots.sort();
				dtSlot.slots = slots;
				dtSlot.slotAvaialble = true;
				isSlotAvailable = true;
			}else{
				dtSlot.slotAvaialble= false;
				dtSlot.slots = new List<PicklistData>();
			}
			slotList.add(dtSlot);
		}
		if(!isSlotAvailable) slotList = new List<SlotsWithDate>();
		return slotList;
	}
	
	// Service Terriorty Interface
	public class TerritoryInfo{
        @AuraEnabled public ServiceTerritoryWorkType territory;
        @AuraEnabled public String selectedTimezone;
        @AuraEnabled public WorkTypeGroup workTypeGroup;
        @AuraEnabled public List<List<TimeMap>> dateList;
    }
	public class SlotsWithDate{
        @AuraEnabled public String dateRec;
        @AuraEnabled public Boolean slotAvaialble;
        @AuraEnabled public List<PicklistData> slots;
    }
    public class SlotWrapper{
        public DateTime startTime;
        public DateTime endTime;
        public List<Id> resources;
        public String territoryId;
    }
	public class PicklistData implements Comparable{
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        @AuraEnabled public DateTime startTime;
        
        public Integer compareTo(Object ObjToCompare) {
            PicklistData dataToSort = (PicklistData) ObjToCompare;
            if (startTime == dataToSort.startTime) return 0;
            if ( startTime > dataToSort.startTime) return 1;
            return -1;  
        }
    }
	public class DateSlotWrapper{
        @AuraEnabled public Date dateRec;
        @AuraEnabled public List<PicklistData> slots;
    }
	public class TimeMap{
        @AuraEnabled public String dateRec;
        @AuraEnabled public String dateRecVisible;
    }
	public class TimeSlotsWithTime{
		@AuraEnabled public String formattedTime;
		@AuraEnabled public List<TimeSlotWrapper> timeSlots;
	}
	public class TimeSlotWrapper{
		
		@AuraEnabled public String slot { get; set; }
		@AuraEnabled public String day { get; set; }
	}            
}