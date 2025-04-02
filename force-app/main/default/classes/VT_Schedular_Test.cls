@isTest
public class VT_Schedular_Test {
    
    static Id serviceTerritoryId;
    static Id workTypeId;
    static Id workTypeGroupId;
    
    @testSetup
    static void setupTestData() {
        
         // Step 1: Create an OperatingHours record
        OperatingHours testOperatingHours = new OperatingHours(Name = 'Test Operating Hours');
        insert testOperatingHours;
        
        TimeSlot testTimeSlots = new TimeSlot (OperatingHoursId =testOperatingHours.Id, DayOfWeek = 'Wednesday', Type = 'Normal', MaxAppointments = 1, StartTime = Time.newInstance(4, 30, 0, 0) , EndTime =Time.newInstance(14, 30, 0, 0)); 
        TimeSlot testTimeSlots2 = new TimeSlot (OperatingHoursId =testOperatingHours.Id, DayOfWeek = 'Friday', Type = 'Normal', MaxAppointments = 1, StartTime = Time.newInstance(13, 30, 0, 0) , EndTime =Time.newInstance(14, 30, 0, 0)); 
        TimeSlot testTimeSlots3 = new TimeSlot (OperatingHoursId =testOperatingHours.Id, DayOfWeek = 'Monday', Type = 'Normal', MaxAppointments = 1, StartTime = Time.newInstance(4, 30, 0, 0) , EndTime =Time.newInstance(14, 30, 0, 0)); 
        TimeSlot testTimeSlots4 = new TimeSlot (OperatingHoursId =testOperatingHours.Id, DayOfWeek = 'Tuesday', Type = 'Normal', MaxAppointments = 1, StartTime = Time.newInstance(4, 30, 0, 0) , EndTime =Time.newInstance(14, 30, 0, 0)); 
        List <TimeSlot> testTimeslotsList = new List <TimeSlot>{testTimeSlots, testTimeSlots2, testTimeSlots3, testTimeSlots4};
        insert testTimeslotsList;
        
        // Step 2: Create a ServiceTerritory and associate OperatingHoursId
        ServiceTerritory testTerritory = new ServiceTerritory(
            Name = 'Test Territory',
            OperatingHoursId = testOperatingHours.Id  // Ensure this is assigned
        );
        insert testTerritory;
        
        // Step 3: Create a WorkType
        WorkType testWorkType = new WorkType(Name = 'Test Work Type', EstimatedDuration = 1);
        insert testWorkType;
        
        // Step 4: Link ServiceTerritory and WorkType
        ServiceTerritoryWorkType testSTWT = new ServiceTerritoryWorkType(
            ServiceTerritoryId = testTerritory.Id,
            WorkTypeId = testWorkType.Id
        );
        insert testSTWT;

        // Create WorkTypeGroup
        WorkTypeGroup workTypeGroup = new WorkTypeGroup(Name = 'Test Work Type Group');
        insert workTypeGroup;
        String mystring = system.now().format();
		mystring = mystring.replaceAll('/','').replaceAll(' ','').replaceAll(':','').replaceAll(',','');
        String mystringAlias = mystring.substring(0, 8);
        Profile prof = [select id from profile where Name='System Administrator'];
        User user = new User();
        user.firstName = 'test1234';
        user.lastName = 'test34542';
        user.profileId = prof.id;
   		user.username = 'test+'+mystring+'@test.com';
        user.email = 'test+'+mystring+'@test.com';
        user.Alias =  mystringAlias;
        user.TimeZoneSidKey ='America/Los_Angeles';
        user.LocaleSidKey = 'en_US';
        user.EmailEncodingKey = 'ISO-8859-1';
        user.LanguageLocaleKey = 'en_US';
        insert user;
        ServiceResource sr = new ServiceResource(Name = 'test', IsActive = true, ResourceType = 'T',RelatedRecordId= user.Id);
        insert sr;
    }
    
   @isTest
    static void testGetTerritoryInfoWithAccessToServiceTerritory() {
        // Call the method with accessServiceTerritory = true
        VT_Schedular.TerritoryInfo info = VT_Schedular.getTerritoryInfo(2, 'Test Territory', true, null);

        // Assertions
        System.assertNotEquals(null, info, 'TerritoryInfo should not be null');
        System.assertNotEquals(null, info.territory, 'Territory should not be null');
        System.assert(info.dateList.size() > 0, 'Date list should not be empty');
    }

    @isTest
    static void testGetTerritoryInfoWithoutAccessToServiceTerritory() {
        // Call the method with accessServiceTerritory = false
        VT_Schedular.TerritoryInfo info = VT_Schedular.getTerritoryInfo(3, 'Test Work Type', false, null);
        // Assertions
        System.assertNotEquals(null, info, 'TerritoryInfo should not be null');
        System.assertNotEquals(null, info.territory, 'Territory should not be null');
    }

    @isTest
    static void testGetTerritoryInfoWithLanguageFilter() {
        // Call the method with a language filter
        VT_Schedular.TerritoryInfo info = VT_Schedular.getTerritoryInfo(1, 'Test Work Type', false, 'Test Work Type Group');
        // Assertions
        System.assertNotEquals(null, info, 'TerritoryInfo should not be null');
        System.assertNotEquals(null, info.territory, 'Territory should not be null');
    }
    
    @isTest
    static void testGetDateList() {
        Test.startTest();
        List<List<VT_Schedular.TimeMap>> result = VT_Schedular.getDateList('GMT', 2, false, false);
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Date list should not be null');
        System.assert(result.size() > 0, 'Date list should contain weeks');
        System.assert(result[0].size() > 0, 'Each week should have at least one day');

        // Check TimeMap format
        VT_Schedular.TimeMap tm = result[0][0];
        System.assertNotEquals(null, tm.dateRec, 'dateRec should not be null');
        System.assertNotEquals(null, tm.dateRecVisible, 'dateRecVisible should not be null');
    }
    
    @isTest
    static void testGetSlotList() {
        // Query an existing AppointmentSchedulingPolicy
        AppointmentSchedulingPolicy schedulingPolicy = [
            SELECT Id FROM AppointmentSchedulingPolicy 
            ORDER BY CreatedDate DESC LIMIT 1
        ];

        ServiceTerritory testTerri = [SELECT Id FROM ServiceTerritory WHERE Name='Test Territory' ];
        ServiceResource testSR = [SELECT Id FROM ServiceResource];
        WorkTypeGroup wtg = [SELECT Id FROM WorkTypeGroup];
        
        String slots = '[{"dateRec":"2024-06-05T12:28:05+0000","dateRecVisible":"Wed Jun, 05 2024"},{"dateRec":"2024-06-06T07:00:00+0000","dateRecVisible":"Thu Jun, 06 2024"},{"dateRec":"2024-06-07T07:00:00+0000","dateRecVisible":"Fri Jun, 07 2024"},{"dateRec":"2024-06-08T07:00:00+0000","dateRecVisible":"Sat Jun, 08 2024"}]';
        String expectedResponse = '[' +
            '  {' +
            '    \"startTime\": \"2024-06-05T19:00:00.000+0000\",' +
            '    \"endTime\": \"2024-06-05T20:00:00.000+0000\",' +
            '    \"resources\": [' +
            '      \"'+testSR.Id+'\"' +
            '    ],' +
            '    \"territoryId\": \"'+testTerri.id+'\"' +
            '  },' +
            '  {' +
            '    \"startTime\": \"2024-06-05T19:00:00.000+0000\",' +
            '    \"endTime\": \"2024-06-05T20:00:00.000+0000\",' +
            '    \"resources\": [' +
            '      \"'+testSR.Id+'\"' +
            '    ],' +
            '    \"territoryId\": \"'+testTerri.id+'\"' +
            '  }' +
            ']';
        lxscheduler.SchedulerResources.setAppointmentCandidatesMock(expectedResponse);
        Test.startTest();
        List<VT_Schedular.SlotsWithDate> slotResults = VT_Schedular.getSlotList(
            testTerri.id, wtg.Id, slots, 'America/Denver'
        );
        Test.stopTest();
        System.assertNotEquals(null, slotResults, 'Slot list should not be null');
    }
    @isTest
    static void testTimeSlotWrapper() {
        // Step 1: Create a new instance of TimeSlotWrapper
        VT_Schedular.TimeSlotWrapper timeSlot = new VT_Schedular.TimeSlotWrapper();
        timeSlot.slot = '10:00 AM - 11:00 AM';
        timeSlot.day = 'Monday';

        // Step 2: Validate the assigned values
        System.assertEquals('10:00 AM - 11:00 AM', timeSlot.slot, 'Slot value should match the assigned value.');
        System.assertEquals('Monday', timeSlot.day, 'Day value should match the assigned value.');

        // Step 3: Test in a List
        List<VT_Schedular.TimeSlotWrapper> slotList = new List<VT_Schedular.TimeSlotWrapper>();
        slotList.add(timeSlot);

        System.assertEquals(1, slotList.size(), 'List should contain one time slot.');
        System.assertEquals('Monday', slotList[0].day, 'The first element in the list should have the correct day.');
    }
    
    @isTest
    static void testCompareTo() {
        // Step 1: Create test instances of PicklistData
        DateTime now = DateTime.now();
        DateTime futureTime = now.addHours(1);
        DateTime pastTime = now.addHours(-1);

        VT_Schedular.PicklistData earlierSlot = new VT_Schedular.PicklistData();
        earlierSlot.label = 'Early Slot';
        earlierSlot.value = 'Slot 1';
        earlierSlot.startTime = pastTime;

        VT_Schedular.PicklistData currentSlot = new VT_Schedular.PicklistData();
        currentSlot.label = 'Current Slot';
        currentSlot.value = 'Slot 2';
        currentSlot.startTime = now;

        VT_Schedular.PicklistData laterSlot = new VT_Schedular.PicklistData();
        laterSlot.label = 'Later Slot';
        laterSlot.value = 'Slot 3';
        laterSlot.startTime = futureTime;

        // Step 2: Test compareTo method
        System.assertEquals(-1, earlierSlot.compareTo(currentSlot), 'Earlier slot should be less than current slot.');
        System.assertEquals(1, laterSlot.compareTo(currentSlot), 'Later slot should be greater than current slot.');
        System.assertEquals(0, currentSlot.compareTo(currentSlot), 'Comparing the same slot should return 0.');

        // Step 3: Test sorting in a List
        List<VT_Schedular.PicklistData> slotList = new List<VT_Schedular.PicklistData>{ laterSlot, currentSlot, earlierSlot };
        
        // Sort the list using compareTo method
        slotList.sort();

        // Step 4: Validate sorting order (earlier -> current -> later)
        System.assertEquals('Early Slot', slotList[0].label, 'The first slot should be the earliest one.');
        System.assertEquals('Current Slot', slotList[1].label, 'The second slot should be the current one.');
        System.assertEquals('Later Slot', slotList[2].label, 'The third slot should be the latest one.');
    }
}