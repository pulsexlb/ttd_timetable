use flutter_rust_bridge::frb;
pub use std::{collections::HashMap, fs};
pub use ttdsave_loader::{
    chunks_reader::{
        ordl::{DispatchRecord, Order, OrderList, OrderType},
        pats::Settings,
        vehs::{VehType, Vehicle},
    },
    data_reader::Value,
    SaveGame,
};

#[frb(mirror(SaveGame))]
#[derive(Debug)]
pub struct Sav {
    pub data: HashMap<String, HashMap<u32, Value>>,
    pub vehs: HashMap<u32, Vehicle>,
    pub ordl: HashMap<u32, OrderList>,
    pub pats: Settings,
}

#[frb(mirror(Order))]
#[derive(Debug)]
pub struct OrderM {
    pub dest: Option<u16>,
    pub ord_type: Option<OrderType>,
    pub travel_time: Option<u32>,
    pub wait_time: Option<u32>,
    pub dispatch_records: Option<DispatchRecord>,
}

#[frb(mirror(DispatchRecord))]
#[derive(Debug, Clone)]
pub struct DispatchRecordM {
    pub start_time: Option<i64>,
    pub name: Option<String>,
    pub slots: Vec<u32>,
}

#[frb(mirror(OrderList))]
#[derive(Debug)]
pub struct OrderListM {
    pub orders: Vec<Order>,
}

#[derive(Debug)]
#[frb(mirror(OrderType))]
pub enum OrderTypeM {
    Begin,
    Nothing,
    GoToStation,
    GoToDepot,
    Loading,
    LeaveStation,
    Dummy,
    GoToWaypoint,
    Conditional,
    Implicit,
    End,
    Invaild,
}

#[frb(mirror(Vehicle))]
#[derive(Debug, Clone)]
pub struct VehicleM {
    pub name: String,
    pub order_list_index: Option<usize>,
    pub owner: u8,
    pub veh_type: VehType,
}

#[frb(mirror(VehType))]
#[derive(Debug, Clone, Copy)]
pub enum VehTypeM {
    RoadVeh,
    AirCraft,
    Train,
    Ship,
}

#[frb(mirror(Settings))]
#[derive(Debug, Clone)]
pub struct SettingsM {
    pub ticks_per_minute: u16,
}

#[flutter_rust_bridge::frb(sync)]
pub fn read_sav(filename: String) -> SaveGame {
    SaveGame::new(&fs::read(filename).unwrap()).unwrap()
}

#[flutter_rust_bridge::frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}
