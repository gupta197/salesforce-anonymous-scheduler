import { LightningElement, track, api } from 'lwc';
import getTerritoryInfo from '@salesforce/apex/VT_Schedular.getTerritoryInfo';
import getSlotList from '@salesforce/apex/VT_Schedular.getSlotList';
export default class VT_schedular extends LightningElement {


    @api serviceTerrorityId;
    @api workTypeGroupId;
    @api workTypeId;
    @api selectedSlotsStartTime;
    @api selectedSlotsEndTime;
    @api selectedSlots;
    @track selectedWeek = 0;
    @track availableSlots = [];
    @track showAvailableSlots = [];
    @api category;

    @track showDay = false; //Show Day wise Slots
    @track navigationOption = [];
    @track slotIndex = 0;
    @track showLoader = false;

    timezone = 'GMT-07:00 Mountain Standard Time (America/Denver)';
    weekListOption = [
        { label: 'Feb 12 - Feb 18', value: 0 },
        { label: 'Feb 19 - Feb 25', value: 1 },
        { label: 'Feb 26 - Mar 3', value: 2 }
    ]

    @api resouceId;
    // Populate weeks dynamically
    get weekOptions() {
        return this.weekListOption;
    }

    get listViewActive(){
        return this.showDay ? 'listview selected' : 'listview';
    }

    get gridViewActive(){
        return this.showDay ? 'gridview' : 'gridview selected';
    }

    fetchTerritoryInfo() {
        this.showLoader = true;
        if(this.category){
            this.category = '%' + this.splitMergedKeywords(this.category) + '%';
        }
        getTerritoryInfo({
            monthCount: 2,
            category: this.category ? this.category : '%Trial Management%',
            accessServiceTerritory: false
        }).then(result => {
            this.serviceTerrorityId = result && result.territory && result.territory.ServiceTerritoryId ? result.territory.ServiceTerritoryId : ""
            this.workTypeId = result && result.territory && result.territory.WorkTypeId ? result.territory.WorkTypeId : ""
            this.workTypeGroupId = result && result.workTypeGroup && result.workTypeGroup.Id ? result.workTypeGroup.Id : "";
            this.timezone = result.selectedTimezone
            if (result.dateList && result.dateList.length) {
                
                this.weekListOption = result.dateList.map((val, index) => {
                    return {
                        label: val[0].dateRecVisible + " - " + val[val.length - 1].dateRecVisible,
                        value: index,
                        dateList: val
                    }
                })
                this.selectedWeek = 0;
                this.getSlots();
            } else {
                this.showLoader = false;
            }
        }).catch(error => {
                this.showLoader = false;
                console.error('Error fetching data:', error.message);
            });
    }

    get checkNextOrPrevious(){
        return this.selectedWeek == this.weekListOption.length ? false : true;
    }

    async getSlots() {
        try {
            let selectedTimeZone =  this.timezone.split("(")
            selectedTimeZone = selectedTimeZone[selectedTimeZone.length - 1].split(")")[0]
            let data = await getSlotList({
                territoryId: this.serviceTerrorityId,
                workTypeGroupId: this.workTypeGroupId,
                dateSlotsFromUI: JSON.stringify(this.weekListOption[this.selectedWeek].dateList),
                selectedTimezone: selectedTimeZone
            });
            if (data && data.length) {
                data.shift();    
                this.availableSlots = data.filter(value => {return value.slots && value.slots.length }).map((day,index) => ({
                    index:index,
                    dateLabel: day.dateRec,
                    uniqueKey: day.dateRec + " index -" + index,
                    date: this.formatDate(day.slots && day.slots.length ? day.slots[0].startTime : this.weekListOption[this.selectedWeek].dateList[index+1].dateRec),
                    showMoreButton : true,
                    isSelected: index == 0? true: false,
                    isShowMoreButtonVisble:day.slots.length > 5 ? true : false,
                    slots: day.slots.map(slot => ({
                        id: slot.startTime + " - " + slot.value,
                        label:slot.label,
                        timeRange: slot.label.split("-")[0] + " " + slot.label.split(" ")[1],
                        details: day.dateRec + " " + slot.startTime,
                        value: slot.value
                    }))
                }));
                this.displaySlotsFormat();
            }

        } catch (error) {
            this.showLoader = false;
            console.error('Error in data:', JSON.stringify(error))
        }

    }
    // Display Slot according to View
    displaySlotsFormat(){
        this.showAvailableSlots = this.availableSlots.map(val => ({...val, slots: val.slots.filter((value,index) => {return index < 5 })}));
        this.showLoader = false;
    }

    // Formating Date to weekday day and month
    formatDate(dateString) {
        const date = new Date(dateString);
        const options = { weekday: 'short', day: 'numeric', month: 'short' };
        const formattedDate = date.toLocaleDateString('en-US', options).toUpperCase();
        // Splitting the formatted date
        const [weekday, day, month] = formattedDate.split(" ");

        // Creating HTML structure
        return {weekday: weekday.split(",")[0], day, month};
    }

    showMoreSlot(event){
        const {index, type} = event.currentTarget.dataset;
        console.log(index, type)
        if(index){
            if(type == 'Loadmore'){
                this.showAvailableSlots[index]= {
                ...this.availableSlots[index],
                    showMoreButton: false
                }
            }else{
                this.showAvailableSlots[index] = {
                    ...this.availableSlots[index],
                    showMoreButton: true,
                    slots: this.availableSlots[index].slots.filter((value,index) => {return index < 5 })
                };
            }
        }
    }

    // Handle slot selection
    handleSlotClick(event) {
        const dataset = event.currentTarget.dataset;
        let value = JSON.parse(dataset.value);
        this.resouceId = value['resources'][0];
        this.selectedSlotsStartTime = this.convertToSalesforceFormat(value['startTime']);
        this.selectedSlotsEndTime = this.convertToSalesforceFormat(value['endTime']);
        this.selectedSlots = dataset.timerange;
        let slotElements = this.template.querySelectorAll('.slot-list');
         slotElements.forEach(slot => {
            if (slot.dataset.id === dataset.id) {
                slot.classList.add('active-slot'); // Apply active style
            } else {
                slot.classList.remove('active-slot'); // Remove active style
            }
        });
    }

    convertToSalesforceFormat(inputDate) {
        let date = new Date(inputDate);
        return date.toISOString();  // Outputs: "2025-02-28T14:15:00.000Z"
    }

    // Handle week change
    handleWeekChange(event) {
        this.showLoader = true;
        if(event.currentTarget && event.currentTarget.dataset && event.currentTarget.dataset.label =='next'){
             this.selectedWeek =  this.selectedWeek + 1;
        } else if(event.currentTarget && event.currentTarget.dataset && event.currentTarget.dataset.label =='previous'){
            this.selectedWeek =  this.selectedWeek - 1;
        }else{
            this.selectedWeek = parseInt(event.detail.value);
        }

        this.getSlots();
    }

    // Show tooltip on hover
    handleSlotHover(event) {
        event.currentTarget.querySelector('.tooltip').style.opacity = '1';
    }

    // Hide tooltip on leave
    handleSlotLeave(event) {
        event.currentTarget.querySelector('.tooltip').style.opacity = '0';
    }

    getDayFromDate(dateString) {
        // Parse the date string
        const date = new Date(dateString);
        // Array of weekday names
        const days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
        // Get the day of the week
        return days[date.getDay()];
    }


    // Fetch data when the component is loaded
    connectedCallback() {
        this.fetchTerritoryInfo();
    }

    splitMergedKeywords(text) {
        return text.replace(/([a-z])([A-Z])/g, '$1 $2'); // Adds a space before uppercase letters
    }
    // Changing / toggle the view of scheduler
    toggleView(event) {
        if(event.target && event.target.dataset && event.target.dataset.view == 'list'){
            this.showDay = true;
        }else{
            this.showDay = false;
        }
        this.displaySlotsFormat();
    }

}