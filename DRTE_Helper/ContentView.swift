//
//  Copyright (c) 2026 Steve Richards
//
//  ContentView.swift
//  DRTE_Helper
//
//  Created by Steve on 7/27/26 from sample code

//TODO: ReTest and get working multiple PID and continous updates
//TODO: Add Simple manual entry interface
//TODO: finish Imperial/Metric display and GB Imperial gallons etc
//TODO: (done) add Info Page credit SwiftOBD2 project and developer
//TODO: update Info and About Pages with manual MPG, restart app info
//TODO: (done) add license info
//TODO: update project page info for submission
//TODO: Review swift UI guidlines to make sure package conforms
//TODO: App Icon
//TODO: Carplay
//TODO: (done) Add to settings (Manual MPG ) for not full time connection (also maybe tank percent or miles since last fill)
//TODO: (partial needs testing) Add setting for WillRestoreState True or False (RestoreState does not work as coded in library)
//TODO: (re-try continous update )


import SwiftUI
import SwiftOBD2
import Combine
import Foundation
import UIKit
import Observation
import WidgetKit
//import DH_MBtrip
import CoreBluetooth


@MainActor
// MARK: - class ViewModel: ObservableObject
@Observable
class ViewModel  {

    @ObservationIgnored
     let defaults = UserDefaults.standard
    
    
    //   let poller = DataPoller(viewModel: viewModel)
    @ObservationIgnored
     lazy var poller = DataPoller(viewModel: self)
  //   var poller = DataPoller()
   
   
     static let  shared = ViewModel()
     var statusText = "Initial"
    
     var pollerTask:         Task<Void, Never>? = nil
    
     var connectionState:    ConnectionState = .disconnected
     var measurements:       [OBDCommand: MeasurementResult] = [:]
     var fuelLevelResponse:  Result<DecodeResult, DecodeError> = .failure(.noData)
     var speedResponse:      Result<DecodeResult, DecodeError> = .failure(.noData)
     var fuelRateResponse:   Result<DecodeResult, DecodeError> = .failure(.noData)   // Liters per hour
     var isLoading = false
     var isActive  = true
     var isPolling = false
     var connStateChgd = false
     var lastTimestamp:           Date? = nil
     var napproximateMPG                = 0.11
     var napproximateMPG_SF             = 0.11
     var approximateGPH: Double         = 0.0
     var approximateLPH: Double         = 0.0
     var approximateIGPH: Double        = 0.0
     var speedInKPH:      Double        = 0.0
     var speedInMPH:      Double        = 0.0
     var capturedVIN:     String = ""
     var protocolName:    String = "Unknown"
     var serviceType:     ConnectionType = .bluetooth
     var capturedPeripheral:  String = "Missing"
     var capturedAdapterName: String = "Missing"
     var capturedServiceType: String = "Missing"
     var capturedOBDProtocol: String = "Missing"
     var capturedELM327:      String = "Missing"
     var rawTelemetryID:      String = "Missing"
     var mismatchID:          String = ""
     var cancellables = Set<AnyCancellable>()
     var obdService: OBDService
    
    
  //  private init() {}
 
    //Setup user saved defaults and working variables between sessions (formerally @Appstorage)
    var firstTimeInitialized: Bool {
        get { getValue(\.firstTimeInitialized, key: "firstTimeInitialized", default: false) }
        set { setValue(\.firstTimeInitialized, key: "firstTimeInitialized", value: newValue) }
    }
    var useUserFE: Bool {
        get { getValue(\.useUserFE, key: "useUserFE", default: false) }
        set { setValue(\.useUserFE, key: "useUserFE", value: newValue) }
    }
    var autoResumeOBDII: Bool {
        get { getValue(\.autoResumeOBDII, key: "autoResumeOBDII", default: false) }
        set { setValue(\.autoResumeOBDII, key: "autoResumeOBDII", value: newValue) }
    }
    var useSimpleInterface: Bool {
        get { getValue(\.useSimpleInterface, key: "useSimpleInterface", default: false) }
        set { setValue(\.useSimpleInterface, key: "useSimpleInterface", value: newValue) }
    }
    var useUniqueID: Bool {
        get { getValue(\.useUniqueID, key: "useUniqueID", default: true) }
        set { setValue(\.useUniqueID, key: "useUniqueID", value: newValue) }
    }
    var getNHTSInfo: Bool {
        get { getValue(\.getNHTSInfo, key: "getNHTSInfo", default: true) }
        set { setValue(\.getNHTSInfo, key: "getNHTSInfo", value: newValue) }
    }
    var displayUnits: Int {
        get { getValue(\.displayUnits, key: "displayUnits", default: 1) }
        set { setValue(\.displayUnits, key: "displayUnits", value: newValue) }
    }
    var pollingInterval: Int {
        get { getValue(\.pollingInterval, key: "pollingInterval", default: 0) }
        set { setValue(\.pollingInterval, key: "pollingInterval", value: newValue) }
    }
    var savedFuelDate: Date {
        get { getValue(\.savedFuelDate, key: "savedFuelDate", default: .distantPast ) }
        set { setValue(\.savedFuelDate, key: "savedFuelDate", value: newValue) }
    }
    var savedFuelLevel: Double {
        get { getValue(\.savedFuelLevel, key: "savedFuelLevel", default: 0) }
        set { setValue(\.savedFuelLevel, key: "savedFuelLevel", value: newValue) }
    }
    var totalDistanceMiles: Double {
        get { getValue(\.totalDistanceMiles, key: "totalDistanceMiles", default: 0) }
        set { setValue(\.totalDistanceMiles, key: "totalDistanceMiles", value: newValue) }
    }
    var totalFuelGallons: Double {
        get { getValue(\.totalFuelGallons, key: "totalFuelGallons", default: 0) }
        set { setValue(\.totalFuelGallons, key: "totalFuelGallons", value: newValue) }
    }
    var fueltankSize: Double {
        get { getValue(\.fueltankSize, key: "fueltankSize", default: 0) }
        set { setValue(\.fueltankSize, key: "fueltankSize", value: newValue) }
    }
    var fueltankSizeOEM: Double {
        get { getValue(\.fueltankSizeOEM, key: "fueltankSizeOEM", default: 0) }
        set { setValue(\.fueltankSizeOEM, key: "fueltankSizeOEM", value: newValue) }
    }
    var naccumulatedFuelEconomy: Double {
        get { getValue(\.naccumulatedFuelEconomy, key: "naccumulatedFuelEconomy", default: 0) }
        set { setValue(\.naccumulatedFuelEconomy, key: "naccumulatedFuelEconomy", value: newValue) }
    }
    var apxnfuelEconomyMPG: Double {
        get { getValue(\.apxnfuelEconomyMPG, key: "apxnfuelEconomyMPG", default: 0) }
        set { setValue(\.apxnfuelEconomyMPG, key: "apxnfuelEconomyMPG", value: newValue) }
    }
    var apxnfuelEconomyMPG_SF: Double {
        get { getValue(\.apxnfuelEconomyMPG_SF, key: "apxnfuelEconomyMPG_SF", default: 0) }
        set { setValue(\.apxnfuelEconomyMPG_SF, key: "apxnfuelEconomyMPG_SF", value: newValue) }
    }
    var totalDistanceMiles_SF: Double {
        get { getValue(\.totalDistanceMiles_SF, key: "totalDistanceMiles_SF", default: 0) }
        set { setValue(\.totalDistanceMiles_SF, key: "totalDistanceMiles_SF", value: newValue) }
    }
    var totalFuelGallons_SF: Double {
        get { getValue(\.totalFuelGallons_SF, key: "totalFuelGallons_SF", default: 0) }
        set { setValue(\.totalFuelGallons_SF, key: "totalFuelGallons_SF", value: newValue) }
    }
    var distanceToEmpty_SF: Double {
        get { getValue(\.distanceToEmpty_SF, key: "distanceToEmpty_SF", default: 0) }
        set { setValue(\.distanceToEmpty_SF, key: "distanceToEmpty_SF", value: newValue) }
    }
    var gallonsRemaining_SF: Double {
        get { getValue(\.gallonsRemaining_SF, key: "gallonsRemaining_SF", default: 0) }
        set { setValue(\.gallonsRemaining_SF, key: "gallonsRemaining_SF", value: newValue) }
    }
    var userEnteredFE: Double {
        get { getValue(\.userEnteredFE, key: "userEnteredFE", default: 0) }
        set { setValue(\.userEnteredFE, key: "userEnteredFE", value: newValue) }
    }
    var obTelemetryID: String {
        get { getValue(\.obTelemetryID, key: "obTelemetryID", default: "NotSet") }
        set { setValue(\.obTelemetryID, key: "obTelemetryID", value: newValue) }
    }

    




    enum LocalUnits: Int, CaseIterable, Identifiable {
        case usg = 1
        case impg = 2
        case ltr = 3
        
        var id: Self { self }
        
        var localizedName: LocalizedStringResource {
            switch self {
            case .usg:  return "US Gallons"
            case .impg: return "Imperial Gallons"
            case .ltr:  return "Liters"
            }
        }
        // Short abbreviation property
            var unitAbrv: String {
                switch self {
                case .usg:  return "USG"  // US Gallon
                case .impg: return "IMPG" // Imperial Gallon
                case .ltr:  return "LTR"  // Liter
                }
            }
        var unitsInt: Int {
            switch self {
                case .usg:  return 1
                case .impg: return 2
                case .ltr:  return 3
            }
        }
        // Static helper to safely look up the name from any Int
        static func localizedNameLU(for rawValue: Int, default defaultUnit: LocalUnits = .usg) ->
             LocalizedStringResource {
            (LocalUnits(rawValue: rawValue) ?? defaultUnit).localizedName
        }
    }



    //#################################  Setup data variables outside of View
    
    //  Some conversion formulas
    //       Convert liters to gallons: \(\text{Gallons per Hour (GPH)} = \text{L/h} \div 3.7854\)
    //       Find GPH: Multiply your \(\text{L/h}\) rate by \(0.264172\) to convert it to Gallons per Hour (GPH).
    //       Find MPH: Ensure your speed is converted to Miles per Hour (\(\text{km/h} \times 0.621371\)).
    // These are instantaneous measurements and must be converted by # of samples / hour
    //
    //    • US MPG to L/100 km: Divide 235.215 by the MPG value (e.g., 30 US MPG ≈ 7.84 L/100 km).
    //    • UK (Imperial) MPG to L/100 km: Divide 282.481 by the MPG value (e.g., 30 UK MPG ≈ 9.42 L/100 km).
    //    • US MPG to UK MPG: Multiply US MPG by 1.201.
    //
    
    //   approximate Miles per Hour
    
    var vehicleSpeed: Double {
        let speedKPH = (try? speedResponse.get())  // speed seems to be KPH
        let speed = Double(speedKPH?.measurementResult?.value ?? 0.0)       //  vehicleSpeed =   // Adjusted minimum for Kilometers or Miles
        let speed_KPH = Measurement(value: speed, unit: UnitSpeed.kilometersPerHour)
        obdDebug("In vehicleSpeed:  speedkph: \(speedKPH)  SpeedMPH: \(speed_KPH.converted(to: .milesPerHour).value) ")
  //      return useMetric ?  speedInKPH.value : speedInKPH.converted(to: .milesPerHour).value
        speedInKPH = speed
        speedInMPH = speed_KPH.converted(to: .milesPerHour).value
        return  speed_KPH.converted(to: .milesPerHour).value
    }
    
    //   approximate Gallons/Liters/Imperial Gallons per Hour (updated only when polling)
    func getFuelRate() {
        let fuelRate = (try? fuelRateResponse.get())
        let fuelRate1 = Measurement(value: (fuelRate?.measurementResult?.value ?? 0.0), unit: UnitVolume.liters)
        approximateGPH = fuelRate1.converted(to: .gallons).value        // convert liters to gallons
        approximateLPH = fuelRate1.value
        approximateIGPH = fuelRate1.converted(to: .imperialGallons).value        // convert liters to gallons
        obdDebug("In getFuelRate: RateGPH: \(approximateGPH) RateIGPH: \(approximateIGPH) RateLPH: \(approximateLPH)")                                                                            // Returns 0.0 if the calculation is exactly 0, otherwise caps the minimum at 0.25
        
    }
    
    
    var gallonsRemaining: Double {
        let fuelLevel = (try? fuelLevelResponse.get())
        let sf = gallonsRemaining_SF.isFinite ? gallonsRemaining_SF : 0.0
        //     obdDebug("In gallonsRemaining:  \(sf)")
        if (fuelLevel?.measurementResult?.value ?? 0.0) > 0 {
            let calcGallonsRemaining = (fuelLevel?.measurementResult?.value ?? 100.0) / 100   * fueltankSize
            if sf == 0.0 {gallonsRemaining_SF = calcGallonsRemaining}
            return calcGallonsRemaining
        } else {
            return sf
        }
    }
    
    
    var distanceToEmpty: Double {
        var mpg: Double = 0.0
        var sf:  Double = 0.0
        if useUserFE  {
            mpg = userEnteredFE.isFinite  ?  userEnteredFE   : 2.4 }
                else {
              if apxnfuelEconomyMPG_SF.isFinite {
                 mpg = apxnfuelEconomyMPG_SF }
                     else {
                 mpg = apxnfuelEconomyMPG.isFinite ? apxnfuelEconomyMPG : 11.3}
           }
        let gr =  gallonsRemaining.isFinite  ? gallonsRemaining  :  gallonsRemaining_SF
              sf = apxnfuelEconomyMPG_SF.isFinite ?
                      (apxnfuelEconomyMPG_SF * gallonsRemaining) : 0.0
        let calcDistanceToEmpty = gr * mpg
   //     obdDebug("In DTE: SF:  \(sf)  gr: \(gr)  mpg: \(mpg)  calcDTE: \(calcDistanceToEmpty) ")
        return calcDistanceToEmpty.isFinite ? calcDistanceToEmpty : sf
    }

                

    var distanceToEmptySinceReset: Double {
            if apxnfuelEconomyMPG == 0 && totalDistanceMiles > 0 && totalFuelGallons > 0 {
                let calc_apxnfuelEconomyMPG = totalDistanceMiles / totalFuelGallons
                return gallonsRemaining *  calc_apxnfuelEconomyMPG
            } else {
                return gallonsRemaining *  apxnfuelEconomyMPG }
      }
          
        
    
    var requestingPID3: [OBDCommand] = [.mode1(.speed)]{
        didSet {
                // Safely get the last item in the array
            if let pid3Command = requestingPID3.last {
                addPID(command: pid3Command)
            }
        }
    }
    
    var requestingPID2: [OBDCommand] = [.mode1(.fuelLevel)]{
        didSet {
                // Safely get the last item in the array
            if let pid2Command = requestingPID2.last {
                addPID(command: pid2Command)
            }
        }
    }
    
    var requestingPID1: [OBDCommand] = [.mode1(.fuelRate)]{
        didSet {
                // Safely get the last item in the array
            if let pid1Command = requestingPID1.first {
                addPID(command: pid1Command)
            }
        }
    }
  
   
    
    func new_ApproximateMPG () {
                    
            var currentSpeed:         Double     = 0.0
            var currentFuelRate:      Double     = 0.0
            
            if connectionState == .connectedToVehicle {} else {
                obdDebug("new_ApproximateMPG not connected > returning /(latestConnectionState) ")
                return
            }

 
       let speed1: Result<DecodeResult, DecodeError> =  speedResponse
       switch speed1 {
           case .success(let currentSpeed1):
               currentSpeed =  currentSpeed1.measurementResult?.value ?? 0.0
               obdDebug("In NAMPG speed:  \(speed1)") //This is KM/H
           case .failure(let error):
               currentSpeed = 0.0
               obdDebug("In NAMPG speed error:  \(error)")
           }
       
       let fuelRate1: Result<DecodeResult, DecodeError> =  fuelRateResponse
       switch fuelRate1 {
           case .success(let currentFuelRate1):
                currentFuelRate = currentFuelRate1.measurementResult?.value ?? 0.0
                obdDebug("In NAMPG fuelRate:  \(fuelRate1)")
           case .failure(let error):
                currentFuelRate = 0.0
                obdDebug("In NAMPG fuelRate error:  \(error)")
           }
       
    
    
            let speedMeasurement = Measurement(value: currentSpeed, unit: UnitSpeed.kilometersPerHour)
            let speedInMPH = speedMeasurement.converted(to: .milesPerHour).value
       
            let speed    =  speedInMPH
            let fuelRate = currentFuelRate
            let payload  = LiveOBD2Payload(
                    timestamp: Date(), // Initialized the EXACT millisecond the cycle completes
                    speedMPH: speed,
                    fuelRateLitersPerHour: fuelRate
                )
                // Send to your calculator
            processPayload(payload)
            
           napproximateMPG    = currentTripMPG.isFinite    ? currentTripMPG : 0.11
           napproximateMPG_SF = currentTripMPG_SF.isFinite ? currentTripMPG_SF : 0.11
        
        obdDebug("In New_ApproximateMPG: napproximateMPG: \(napproximateMPG)  napproximateMPG_SF: \(napproximateMPG_SF)  ")

      //      return  currentTripMPG
            }
    
    var currentTripMPG: Double {
            guard totalFuelGallons > 0 else { return 0.0 }
        
            let currentUnit = ViewModel.LocalUnits(rawValue: displayUnits) ?? .usg
            let (tripMPG) =
            switch currentUnit {
                case .usg:
                    (totalDistanceMiles / totalFuelGallons)
                case .impg:
                    (totalDistanceMiles / (totalFuelGallons * 0.8326741846))
                case .ltr:
                    (totalDistanceMiles / totalFuelGallons) // Liter convers handled in view
              }
                  
            return tripMPG
        
        }
    
    var currentTripMPG_SF: Double {
            guard totalFuelGallons_SF > 0 else { return 0.0 }
        
        let currentUnit = ViewModel.LocalUnits(rawValue: displayUnits) ?? .usg
        let (tripMPG) =
        switch currentUnit {
            case .usg:
                (totalDistanceMiles_SF / totalFuelGallons_SF)
            case .impg:
                (totalDistanceMiles_SF / (totalFuelGallons_SF * 0.8326741846))
            case .ltr:
                (totalDistanceMiles_SF / totalFuelGallons_SF) // Liter convers handled in view
          }
              
        return tripMPG
        
        }
    
    // A clean payload representing one cohesive moment in time
    struct LiveOBD2Payload {
        let timestamp: Date
        let speedMPH: Double
        let fuelRateLitersPerHour: Double
        }
  
    //
    //####################################    AI Provided MPG Calculation
    //


        
        func processPayload(_ payload: LiveOBD2Payload) {
                
            guard let previousTime = lastTimestamp else {
                      lastTimestamp = payload.timestamp
                      return}
                    
                
        
                let timeIntervalSeconds = payload.timestamp.timeIntervalSince(previousTime)
        
                // ⚠️ Live Stream Protection: If the time gap between updates is greater
                // than 2 seconds, assume a Bluetooth hiccup occurred. Drop this interval's
                // math to prevent massive fuel/distance calculation spikes.
                guard timeIntervalSeconds < 2.0 else {
                    lastTimestamp = payload.timestamp // Reset baseline and skip math
                    return
                }
        
                let timeIntervalHours = timeIntervalSeconds / 3600.0
            obdDebug("In NAMPGprocessPayLoad: speed: \(payload.speedMPH)  FuelRate: \(payload.fuelRateLitersPerHour)  ")
        
                // Proceed with accurate real-time incremental math
                totalDistanceMiles    += payload.speedMPH * timeIntervalHours
                totalDistanceMiles_SF += payload.speedMPH * timeIntervalHours
        
                let litersBurned     = payload.fuelRateLitersPerHour * timeIntervalHours
           
            
            
                totalFuelGallons    += (litersBurned / 3.785411784)
                totalFuelGallons_SF += (litersBurned / 3.785411784)
            
               obdDebug("In NAMPGprocessPayLoad: LitersBurned: \(litersBurned) Accumulated_GallonsBurned: \(totalFuelGallons) TotalDistance: \(totalDistanceMiles)  ")
        
                lastTimestamp = payload.timestamp
            }
        

    
    init(obdService: OBDService = OBDService(connectionType: .bluetooth)) {
            self.obdService = obdService
            setupBindings()
        }
    

//    init(obdService: OBDService = OBDService(connectionType: .bluetooth)) {
//        obdDebug(" === Trace === In ViewModel func  init.obdService ")
//        self.obdService = obdService
//        obdService.$connectionState
//            .receive(on: DispatchQueue.main)
//            .assign(to: \.connectionState, on: self)
//            .store(in: &cancellables)
//    }
    

    

    private func setupBindings() {
        obdService.$connectionState
            .receive(on: DispatchQueue.main)
            .assign(to: \.connectionState, on: self)
            .store(in: &cancellables)
    }
    
    
    
    
    
    
    func getValue<T>(_ keyPath: KeyPath<ViewModel, T>, key: String, default defaultValue: T) -> T {
           access(keyPath: keyPath)
           return defaults.object(forKey: key) as? T ?? defaultValue
       }

    func setValue<T>(_ keyPath: KeyPath<ViewModel, T>, key: String, value: T) {
        withMutation(keyPath: keyPath) {
            defaults.set(value, forKey: key)
        }
    }
    
    
   // MARK: - startContinousUpdates
    func startContinousUpdates() {
        obdDebug(" === Trace === In ViewModel func  startContinousUpdates ")
        obdService.startContinuousUpdates([.mode1(.fuelLevel) ])
            //   obdService.startContinuousUpdates([.mode1(.fuelLevel), .mode1(.fuelRate), .mode1(.speed)])// You can add more PIDs
            .sink { completion in
                print(completion)
            } receiveValue: { measurements in
                self.measurements = measurements
                    //     obdDebug("Returned measurements from continous update \(measurements)  ")
            }
            .store(in: &cancellables)
    }
    
    
    
    func addPID(command: OBDCommand) {
        obdDebug(" === Trace === In ViewModel func  addPID ")
        obdService.addPID(command)
            //  obdInfo("AddPID ContentView command  - command: \(command)", category: .service)
        obdInfo("""
                obdDebug("addPID ContentView command  - command: \(command)
                """)
    }
    
    func stopContinuousUpdates() {
        obdDebug(" === Trace === In ViewModel func  stopContinousUpdates ")
        cancellables.removeAll()
    }
    
    func startConnection() async throws  {
        obdDebug(" === Trace === In ViewModel func  startConnection ")
       // var capturedVIN: String = ""
        do {
            let obd2info = try await obdService.startConnection(preferedProtocol: nil)
            //let obd2info = try await obdService.startConnection(preferedProtocol: .protocol7)
            print(obd2info ?? "missing obd2info")
            obdDebug("StartConnection obd2info returned: \(obd2info.vin) ")
            capturedVIN = obd2info.vin ?? "missing"
            capturedPeripheral = obdService.connectedPeripheral?.name ?? "Missing"
            capturedAdapterName = obdService.adapterName ?? "Unknown Adapter" // -> "VEEPEAK"
            capturedServiceType = obdService.serviceUUID ?? "Unknown"         // -> "FFF0"
            capturedELM327      = obdService.elmVersion ?? "Unknown"         // -> EMM327 v1.5
            capturedOBDProtocol = "\(obd2info.obdProtocol)"          // -> "ISO 15765-4 (CAN 11/500)"
            obdDebug("StartConnection:  CV: \(capturedVIN) CP:\(capturedPeripheral) ")
            obdDebug("StartConnection:  CA: \(capturedAdapterName) CS:\(capturedServiceType) ")
            obdDebug("StartConnection:  COP: \(capturedOBDProtocol)  ")
            
            if useUniqueID {
                obdDebug("StartConnection:  obTelemetryID:  \(obTelemetryID)  ")
               // dump(obTelemetryID)
                if obTelemetryID == "NotSet" || obTelemetryID == nil || obTelemetryID == "" {
                    obTelemetryID = ReversibleVIN.encode(capturedVIN)} // set for first time
         //   obTelemetryID = "NotSet" // for testing
                rawTelemetryID = ReversibleVIN.decode(obTelemetryID) ?? "NotSet"
                if rawTelemetryID == capturedVIN {                     // matches, ok to proceed
                    obTelemetryID = ReversibleVIN.encode(capturedVIN)
                    mismatchID = ""}
                else {
                    // stop connection
                    // set error
                    mismatchID = "Current ID does not match saved ID"
                }
            }
            
           } catch {
            print("Failed to connect: \(error)")
            throw error
        }
        
      //  let obd2info = try await obdService.startConnection(preferedProtocol: .protocol7)
      //  let obd2info = try await obdService.startConnection()
              
    }
    
    func stopConnection()  {
        obdDebug(" === Trace === In ViewModel func  stopConnection")
        obdService.stopConnection()
    }
    
    func connectOBDII() {
        Task {
            do {
                pollerTask?.cancel()
                stopPolling()
                stopConnection()
                try await startConnection()
                // ⚠️ SKIPPED if startConnection() throws an error:
            //    if let vin = try await obdService.requestVIN() {
                ViewModel.shared.connStateChgd = true
                // Pass the view model reference directly to the actor
                // let poller = DataPoller(viewModel: viewModel)
                
                pollerTask = Task {
                    isPolling =  true
                    isActive = true
                    await poller.startPolling(interval: UInt64(pollingInterval), isPolling: isPolling)
                }
            } catch {
                print("Connectionn error: \(error.localizedDescription)")
                print("Connection error: \(error)")
                ViewModel.shared.connStateChgd = false
            }
        }
    }
  

    func disconnectOBDII()  {
        pollerTask?.cancel()
        stopPolling()
        stopConnection()
  //      ViewModel.shared.connStateChgd = false // Originaly was this
        ViewModel.shared.connStateChgd = true    // But perhaps it should be this?
        
    }
  
        
        
    
    func switchConnectionType() {
        obdDebug(" === Trace === In ViewModel func  switchConnectionType")
        obdService.switchConnectionType(.bluetooth)
    }
    
    func getStatus() async {
        obdDebug(" === Trace === In ViewModel func  getStatus")
        
        obdDebug("displayUnits: \(displayUnits) localname: \(String(localized: LocalUnits.localizedNameLU(for: displayUnits, default: .ltr))) ")
        obdDebug("displayUnits: \(displayUnits) shortname: \(LocalUnits(rawValue: displayUnits)?.unitAbrv ?? "USG") ")
        
        let status = try? await obdService.getStatus()
        if let status = status {
            switch status {
            case .success(let decodeResult):
               obdDebug("In getStatus: Status is \(decodeResult)")
            case .failure(let error):
               obdDebug("In getStatus: Error is \(error)")
            }
        } else {
            obdDebug("In getStatus: Status is nil")
        }
        print(status ?? "nil")
    }
    
    func getTroubleCodes() async {
        obdDebug(" === Trace === In ViewModel func  getTroubleCodes ")
        let troubleCodes = try? await obdService.scanForTroubleCodes()
        print(troubleCodes ?? "nil")
    }
    
    
        // MARK: - fetchOBDDatafuelRate
    func fetchOBDDatafuelRate() async ->Result<DecodeResult, DecodeError>  {
        obdDebug(" === Trace === In ViewModel func  fetchOBDDatafuelRate")
        let fuelRateCommand = OBDCommand.mode1(.fuelRate)
        self.isLoading = true
        defer { self.isLoading = false  }         // Ensure isLoading resets when the function exits
        
        do {
         //   let response: Result<DecodeResult, DecodeError> = try await obdService.sendCommand(fuelRateCommand)
            let response = try await obdService.sendCommand(fuelRateCommand) ?? .failure(.invalidData)
            self.fuelRateResponse = response
            
            switch response {
                case .success(let decodeResult):
                    let measurements = decodeResult
                    obdDebug("In fetchOBDDataFuelRate - fuelRateResponse: \(decodeResult)")
                    obdDebug("In fetchOBDDataFuelRate - measurements: \(measurements)")
                    obdDebug("In fetchOBDDatafuelRate: MeasurmentResult: \(String(describing: DecodeResult.self)) )")
                    obdDebug("In fetchOBDDatafuelRate: measurments.self: \(measurements.self) )")
                    obdDebug("In fetchOBDDatafuelRate: decodeResult    : \(decodeResult) ")
                    let fuelRate = (try?  fuelRateResponse.get())
                    obdDebug("In fetchOBDDatafuelRate: fuelRateResponse   : \(fuelRate?.measurementResult?.value ?? 0) ")
                    
                    return .success(decodeResult)
                case .failure(let error):
                    obdDebug("Error decoding OBD data: \(error)")
                    return .failure(error)
            }
        } catch {
            print("Network or communication error: \(error)")
            return .failure(.noData) // Fallback error mapping
        }
    }
    
        //
        //    func fetchOBDDatafuelLevel()  async throws ->   [OBDCommand: MeasurementResult] {
        //    func fetchOBDDatafuelLevel()  async throws -> Result<DecodeResult, DecodeError>{
        // MARK: - fetchOBDDatafuelLevel
    
    func fetchOBDDatafuelLevel() async ->Result<DecodeResult, DecodeError>  {
        obdDebug(" === Trace === In ViewModel func  fetchOBDDatafuelLevel")
        let fuelLevelCommand = OBDCommand.mode1(.fuelLevel)
        self.isLoading = true
        defer { self.isLoading = false  }         // Ensure isLoading resets when the function exits
        
        do {
         //   let response: Result<DecodeResult, DecodeError> = try await obdService.sendCommand(fuelLevelCommand)
            let response = try await obdService.sendCommand(fuelLevelCommand) ?? .failure(.invalidData)
            self.fuelLevelResponse = response
            
            switch response {
                case .success(let decodeResult):
                    let measurements = decodeResult
                    obdDebug("In fetchOBDDataFuelLevel - fuelLevelResponse: \(decodeResult)")
                    obdDebug("In fetchOBDDataFuelLevel - measurements: \(measurements)")
                    obdDebug("In fetchOBDDataFuellevel: MeasurmentResult: \(String(describing: DecodeResult.self)) )")
                    obdDebug("In fetchOBDDataFuelLevel: measurments.self: \(measurements.self) )")
                    obdDebug("In fetchOBDDataFuelLevel: decodeResult    : \(decodeResult) ")
                    let fuelLevel = (try?  fuelLevelResponse.get())
                    obdDebug("In fetchOBDDataFuelLevel: fuelLevelResponse : \(fuelLevel?.measurementResult?.value ?? 0.0, default: "%3.2f" ) %" )
                    
                    return .success(decodeResult)
                case .failure(let error):
                    obdDebug("Error decoding OBD data: \(error)")
                    return .failure(error)
            }
        } catch {
            print("Network or communication error: \(error)")
            return .failure(.noData) // Fallback error mapping
        }
    }
    
    
        // MARK: - fetchOBDDataSpeed
    func fetchOBDDataSpeed() async ->Result<DecodeResult, DecodeError>  {
        obdDebug(" === Trace === In ViewModel func  fetchOBDDataSpeed")
        let speedCommand = OBDCommand.mode1(.speed)
        self.isLoading = true
        defer { self.isLoading = false  }         // Ensure isLoading resets when the function exits
        
        do {
          //  let response: Result<DecodeResult, DecodeError> = try await obdService.sendCommand(speedCommand)
            let response = try await obdService.sendCommand(speedCommand) ?? .failure(.invalidData)
            self.speedResponse = response
            
            switch response {
                case .success(let decodeResult):
                    let measurements = decodeResult
                    obdDebug("In fetchOBDDataspeed - speedResponse: \(decodeResult)")
                    obdDebug("In fetchOBDDataspeed - measurements: \(measurements)")
                    obdDebug("In fetchOBDDataspeed: MeasurmentResult: \(String(describing: DecodeResult.self)) )")
                    obdDebug("In fetchOBDDataspeed: measurments.self: \(measurements.self) )")
                    obdDebug("In fetchOBDDataspeed: decodeResult    : \(decodeResult) ")
                    obdDebug("In fetchOBDDataspeed: speedResponse   : \(String(describing: Result<DecodeResult, DecodeError>.success))" )
                    
                    return .success(decodeResult)
                    
                case .failure(let error):
                    obdDebug("Error decoding OBD data: \(error)")
                    return .failure(error)
            }
        } catch {
            print("Network or communication error: \(error)")
            return .failure(.noData) // Fallback error mapping
        }
    }
    

    func stopPolling()   {
         obdDebug(" === Trace === In ViewModel func  stopPolling")
         isPolling  = false
            //   viewModel.isPolling = false
    }
 
    /// Complete cleanup of all cancelables, instance memory, and active connections
    func clearAllMemoryAndInstance() {
        // 1. Cancel all active publishers/subscriptions immediately
        cancellables.forEach { $0.cancel() }
        cancellables.removeAll()
        
        // 2. Disconnect from adapter/vehicle if service is still active
        // This stops internal timers and background polling loops
     //   obdService.disconnect()
        
        // 3. Clear delegate properties to break strong reference retain cycles
     //   obdService.delegate = nil
        
        // 4. Nil out the instance so ARC can safely deallocate it from memory
        // obdService = nil
    }
 
    func resetService(obdService: OBDService = OBDService(connectionType: .bluetooth)) {
        obdDebug(" === Trace === Resetting OBDService in ViewModel ")
        
        // 1. Cancel existing Combine subscriptions so the old service stops emitting
        cancellables.removeAll()
        
        // 2. Replace with a fresh OBDService instance
        self.obdService = obdService
        
        // 3. Re-attach the Combine listener
        setupBindings()
    }
    
    
    func ClearSinceFillAccumulator() {
        obdDebug(" === Trace === In ViewModel func  ClearSinceFillAccumulator")
        disconnectOBDII()
        gallonsRemaining_SF       = 0.0
        distanceToEmpty_SF        = 0.0
        totalDistanceMiles_SF     = 0.0 //new algorithm
        totalFuelGallons_SF       = 0.0
        apxnfuelEconomyMPG_SF     = 0.0
        connectOBDII()
        //  accumulatedFuelEconomy_SF = 0.0
        //  fuelEconomyCount_SF       = 0
        //  fuelEconomy_SF            = 0.0
        //   approximate_MPG_SF        = 0.0
        //   approximate_KPL_SF        = 0.0
    }
    
}



struct ReversibleVIN {
    // Simple repeating mask (keeps it in the obfuscation/encoding category)
    private static let mask: [UInt8] = [0x4B, 0x19, 0x7A, 0x3C, 0x55, 0x2E]
    
    /// Encodes a VIN into an obfuscated hex string.
    static func encode(_ vin: String) -> String {
        let cleanVIN = vin
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        
        let bytes = Array(cleanVIN.utf8)
        let encodedBytes = bytes.enumerated().map { index, byte in
            byte ^ mask[index % mask.count]
        }
        
        return encodedBytes.map { String(format: "%02x", $0) }.joined()
    }
    
    /// Reverses the hex string back into the original VIN.
     static func decode(_ hex: String) -> String? {
        guard hex.count % 2 == 0 else { return nil }
        
        var bytes: [UInt8] = []
        var index = hex.startIndex
        
        while index < hex.endIndex {
            let nextIndex = hex.index(index, offsetBy: 2)
            let byteString = hex[index..<nextIndex]
            guard let byte = UInt8(byteString, radix: 16) else { return nil }
            bytes.append(byte)
            index = nextIndex
        }
        
        let decodedBytes = bytes.enumerated().map { idx, byte in
            byte ^ mask[idx % mask.count]
        }
        
        return String(bytes: decodedBytes, encoding: .utf8)
    }
}


// MARK: - Update Widget with DTE entries, connection status
struct DistanceToEmpty {
    
    
 //   @Bindable  private var viewModel = ViewModel()
    
//==========================
  func updateWidgetDTE(to distanceSinceFill: Double, and distanceSinceReset: Double) {
        
        
        var  connectedState:  Bool = false
        var  latestConnectionState: ConnectionState = .disconnected
        var timer: Timer?
        
        latestConnectionState = ViewModel.shared.connectionState
      
      obdDebug("In DistanceToEmpty - latestConnSt: \(latestConnectionState)  ConnSt: \(connectedState)")
      
     
//==========================
        func startReloading() {
            // Stop any existing timer
            stopReloading()
            
            // 1. Run immediately the first time
            WidgetCenter.shared.reloadAllTimelines()
            
            // 2. Schedule to run every 10 minutes (600 seconds) (see DRTE_Widget Timeline)
//            timer = Timer.scheduledTimer(withTimeInterval: 600, repeats: true) { _ in
//                WidgetCenter.shared.reloadAllTimelines()
//            }
        }
        
//==========================
        func stopReloading() {
            timer?.invalidate()
            timer = nil
        }
        
//==========================

        if  latestConnectionState == .connectedToVehicle {
              connectedState = true}
        else {
              connectedState = false}
        
        SharedDefaults.suite.set(distanceSinceFill,               forKey: SharedDefaults.Keys.distanceSinceFill)
        SharedDefaults.suite.set(distanceSinceReset,              forKey: SharedDefaults.Keys.distanceSinceReset)
        SharedDefaults.suite.set(connectedState,                  forKey: SharedDefaults.Keys.connectionState)
        SharedDefaults.suite.set(ViewModel.shared.connStateChgd,  forKey: SharedDefaults.Keys.connStateChgd)
        
        obdDebug(" === Trace === In widget=DistanceToEmpty func  updateWidgetDTE")
        obdDebug("In DistanceToEmpty - Passed DTE: \(distanceSinceFill)  SR: \(distanceSinceReset)")
        obdDebug("In DistanceToEmpty - Passed IsConnChgd: \(ViewModel.shared.connStateChgd)  ConnSt: \(connectedState)")
        
        // Force the widget to refresh immediately
        // WidgetCenter.shared.reloadAllTimelines()
        
      //  if !connectedState {startReloading() }
        if ViewModel.shared.connStateChgd {
            Task {
                try await Task.sleep(for: .seconds(2))
            }
            startReloading()
            ViewModel.shared.connStateChgd = false
            }
        
       

        }
        
    }




// MARK: - Allow Widget to send info back to main app
@MainActor
@Observable
final class DataStore {
    static let shared = DataStore()
    
    private var distanceToEmptyWidget: DistanceToEmpty
    var statusMessage: String = "Idle"
    var connectedState: Bool = false
    
    // Computed property always returns the live state from ViewModel.shared
    var latestConnectionState: ConnectionState {
        ViewModel.shared.connectionState
    }
    
    private init() {
        self.distanceToEmptyWidget = DistanceToEmpty()
        self.connectedState = (ViewModel.shared.connectionState == .connectedToVehicle)
    }
    
    func triggerAction() async {
        statusMessage = "Action triggered from widget!"
        
        // 1. Check the LIVE connection state from ViewModel.shared
        let isCurrentlyConnected = (ViewModel.shared.connectionState == .connectedToVehicle)
        
        obdDebug("""
                 In MainAppController - \
                 ConnSt: \(isCurrentlyConnected)
                 """)
        
        // 2. Toggle connection on ViewModel.shared
        if !isCurrentlyConnected {
            ViewModel.shared.connectOBDII()
            self.connectedState = true
        } else {
            ViewModel.shared.disconnectOBDII()
            self.connectedState = false
        }
        
        obdDebug("""
            Executed inside the main app process!\n
            DataStore Instance address:, \(ObjectIdentifier(self))\n
            ViewModel Instance address:, \(ObjectIdentifier(ViewModel.shared))
         """)
         
         
        // Force the widget to refresh immediately
        WidgetCenter.shared.reloadAllTimelines()
    }
}


//
//####################################    Main Page
//

// MARK: - Content View
struct ContentView: View {
    
    @Environment(\.dismiss)                 private var dismiss
    @Environment(\.restartApp)                      var restartApp: () -> Void
    @Environment(ViewModel.self)            private var viewModel
    
    @State  private var distanceToEmptyToWidget = DistanceToEmpty()
    @State  private var obdService      = OBDService()
    @State  private var bluetoothManager = BluetoothManager()
    
    @State          var latestConnectionState: ConnectionState = .disconnected
    @State  private var StopbuttonText  = "Stop Polling"
    @State  private var StartbuttonText = "Restart Polling"
    //    @State          var pollerTask: Task<Void, Never>? = nil
    
    @State  private var isShowingSettings = false
    @State  private var showMenu = false
    @State  private var currentDTE: Double = 0.0
    @State  private var inputString:     String = ""
    @State  private var showAlert = false
    @FocusState private var isFieldFocused:    Bool
    
    
    
    //
    //#################################  View to Display data
    // MARK: - some View
    var body: some View {
        
        
        NavigationStack {
            
            
            
            
            if viewModel.useSimpleInterface {
                Form {
                    VStack(spacing: 5) {
                        Section() {
                            HStack (spacing: 2) {
                                Text("Current Vehicle DTE Display:")
                                //  Spacer()
                                TextField("DTE Value", text: $inputString)
                                    .focused($isFieldFocused)
                                    .multilineTextAlignment(.trailing)
                                    .textFieldStyle(.roundedBorder)
                                    .keyboardType(.decimalPad)
                                //      .touchHelp("\(helpOEMTank)")
                                    .onChange(of: isFieldFocused) { _, isFocused in
                                        if !isFocused {
                                            commitCurrentDTE()
                                        }
                                    }
                                
                            }
                            
                            Spacer()
                            Text("Pull down to caclulate and dismiss keyboard")
                                .font(.caption)
                            Spacer()
                            VStack(spacing: 25) {
                                Text("Distance Remaining to Empty: ")
                                    .multilineTextAlignment(.trailing)
                                    .textFieldStyle(.roundedBorder)
                                    .bold()
                                    .cornerRadius(10)
                                    .foregroundStyle(.black)
                                    .font(.title2)
                                var calculatedDTE: Double { return ( (currentDTE * viewModel.fueltankSize ) / viewModel.fueltankSizeOEM )}
                                Text("\(calculatedDTE,  format: .number.precision(.fractionLength(2)))  ")
                                    .multilineTextAlignment(.trailing)
                                    .textFieldStyle(.roundedBorder)
                                    .bold()
                                    .cornerRadius(10)
                                    .foregroundStyle(.black)
                                    .font(.largeTitle)
                                    .onChange(of: calculatedDTE) { _, newValue in
                                        if newValue  > 0 {
                                            distanceToEmptyToWidget.updateWidgetDTE( to: calculatedDTE, and: 999.99 )
                                        }    }
                            }
                            
                            Spacer()
                            Spacer()
                        }
                    }
                }
                // Action Buttons
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Menu {
                            NavigationLink(destination: SettingsView() ) {
                                Label("Settings", systemImage: "gearshape")
                            }
                            NavigationLink(destination: LocalizationSetup() ) {
                                Label("Localization Setup", systemImage: "globe")
                            }
                            NavigationLink(destination: InfoView() ) {
                                Label("Info", systemImage: "info.circle")
                            }
                            NavigationLink(destination: LegalView() ) {
                                Label("Legal", systemImage: "scroll")
                            }
                            NavigationLink(destination: AboutView() ) {
                                Label("About", systemImage: "star")
                            }
                            Button(action: {
                                SetFromUserRestore(viewModel.autoResumeOBDII)
                                viewModel.disconnectOBDII()
                                //                                pollerTask?.cancel()
                                //                                viewModel.stopPolling()
                                //                                viewModel.stopConnection()
                                obdService.resetComms()
                                viewModel.clearAllMemoryAndInstance()
                                bluetoothManager.hardResetBluetoothStack()
                                ViewModel.shared.connectionState = .disconnected
                                restartApp()
                                viewModel.resetService()
                            }) {
                                Label("Restart App", systemImage: "arrow.clockwise")
                            }
                        } label: {
                            Image(systemName: "line.3.horizontal")
                        }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
                
            }  // end of Simple Interface IF statement
            
            else { // non-simple interface display follows
                
                let  latestConnectionState = ViewModel.shared.connectionState
                let currentUnit = ViewModel.LocalUnits(rawValue: viewModel.displayUnits) ?? .usg
                
                let (displaySpeed, displayUnit, displayEconomy, displayLevel, displayRemain,
                     displayRangeSF, displayTotDist, displayECSF, displayECRST, displayRemainRST) =
                
                switch currentUnit {
                        
                    case .usg:
                        (viewModel.speedInMPH, "MPH", "MPG", "Gallons", viewModel.gallonsRemaining,
                         viewModel.distanceToEmpty, viewModel.totalDistanceMiles, viewModel.apxnfuelEconomyMPG_SF,
                         viewModel.apxnfuelEconomyMPG, viewModel.distanceToEmptySinceReset )
                    case .impg:
                        // (viewModel.speedInMPH, "MPH", "iMPG", "Imperial Gallons", (viewModel.gallonsRemaining  * 0.8326741846),
                        (viewModel.speedInMPH, "MPH", "iMPG", "Imperial Gallons", (viewModel.gallonsRemaining  * 1),
                         (viewModel.distanceToEmpty ), viewModel.totalDistanceMiles, viewModel.apxnfuelEconomyMPG_SF,
                         viewModel.apxnfuelEconomyMPG, viewModel.distanceToEmptySinceReset)
                    case .ltr:
                        (viewModel.speedInKPH, "KPH", "L/100 km", "Liters",  (viewModel.gallonsRemaining  * 3.785411784),
                         (viewModel.distanceToEmpty * 1.609344), (viewModel.totalDistanceMiles * 1.609344),
                         (235.215 / viewModel.apxnfuelEconomyMPG_SF ), (235.215 / viewModel.apxnfuelEconomyMPG ),
                         (viewModel.distanceToEmptySinceReset * 1.609344) )
                    default:
                        (viewModel.vehicleSpeed, "MPH?", "MPG", "Gallons", viewModel.gallonsRemaining,
                         viewModel.distanceToEmpty, viewModel.totalDistanceMiles, viewModel.apxnfuelEconomyMPG_SF,
                         viewModel.apxnfuelEconomyMPG, viewModel.distanceToEmptySinceReset   ) // Or whichever speed applies to Imperial Gallons
                }
                
                Form {
                    
                    VStack(spacing: 5) {
                        Text("Connection State: \(String(describing: latestConnectionState)) ")
                            .bold()
                            Spacer()
                            .onChange(of: latestConnectionState) {
                                ViewModel.shared.connStateChgd = true
                                distanceToEmptyToWidget.updateWidgetDTE( to: viewModel.distanceToEmpty, and: viewModel.distanceToEmptySinceReset )
                            }
                         //   if ViewModel.shared.connectionState == .connectedToVehicle {
                                    .onChange(of: viewModel.mismatchID) {
                                        showAlert = true
                                    }
                                    .alert("Device/Data Mis-Match", isPresented: $showAlert) {
                                        Button("Acknowledge", role: .cancel) { }
                                    } message: {
                                        Text("""
                                             Message: \(viewModel.mismatchID). \n \n
                                          Either uninstall and then reinstall app, or \
                                          Disconnect from OBD2, then go to Settings and \
                                          Clear both Accumulators. Or do nothing but data \
                                          may be incorrect, turn off Use Unique VehicleID \
                                          in Settings.
                                          """)
                                    }
                                    
                        //    }
                                
                    if ViewModel.shared.connectionState == .connectedToVehicle {
                            Text("     Fuel Rate Usage: ")
                                .onAppear {viewModel.getFuelRate()}
                            Text("""
                                 LPH: \(viewModel.approximateLPH, format: .number.precision(.fractionLength(2)))  \
                                 GPH: \(viewModel.approximateGPH,  format: .number.precision(.fractionLength(2)))  \
                                 IGPH: \(viewModel.approximateIGPH,  format: .number.precision(.fractionLength(2)))
                                """)
                            .font(.footnote)
                            .bold()
                        } else {
                            Text("     Fuel Rate Usage:  N/A  ")
                        }
                        
                        // Fuel Tank Level Section in Percent %
                        if ViewModel.shared.connectionState == .connectedToVehicle {
                            let fuelLevel = (try? viewModel.fuelLevelResponse.get())
                            Text("Fuel Tank Level: \(fuelLevel?.measurementResult?.value ?? 0.0, format: .number.precision(.fractionLength(2))) %")
                        } else {
                            Text("Fuel Tank Level:  N/A  ")
                        }
                        
                        
                        // Default to .usg if rawValue is invalid (matches your original ?? "USG" fallback)
                        
                        
                        // Vehicle Speed Section
                        if ViewModel.shared.connectionState == .connectedToVehicle {
                            Text("Vehicle Speed \(displayUnit): \(displaySpeed, format: .number.precision(.fractionLength(2))) ")
                        } else {
                            Text("Vehicle Speed: N/A  ")
                        }
                        
                        
                        // Extracted computed math results displayed safely
                        HStack {
                            Text("\(displayLevel) Remaining:  ")
                            //   if ViewModel.shared.connectionState == .connectedToVehicle {
                            Text("\((displayRemain), format: .number.precision(.fractionLength(2))) ")  // FTS: \(fueltankSize, format: .number.precision(.fractionLength(2)))")
                                .onChange(of: viewModel.gallonsRemaining) { _, newValue in
                                    if newValue  > 0 {
                                        viewModel.gallonsRemaining_SF = viewModel.gallonsRemaining }    }
                            //                                .onChange(of: viewModel.fuelEconomy_SF ) { _, newValue in
                            //                                      if newValue  > 0 {
                            //                                          viewModel.approximate_MPG_SF = viewModel.fuelEconomy_SF }    }
                                .onChange(of: viewModel.distanceToEmpty) { _, newValue in
                                    if newValue  > 0 {
                                        viewModel.distanceToEmpty_SF = viewModel.distanceToEmpty  } }
                            
                                .onChange(of: viewModel.distanceToEmpty) { _, newValue in
                                    if newValue  > 0 {
                                        distanceToEmptyToWidget.updateWidgetDTE( to: viewModel.distanceToEmpty, and: viewModel.distanceToEmptySinceReset )
                                    }
                                }
                                .onChange(of: viewModel.approximateLPH) { _, newValue in
                                    if newValue  > 0 {
                                        distanceToEmptyToWidget.updateWidgetDTE( to: viewModel.distanceToEmpty, and: viewModel.distanceToEmptySinceReset )
                                    }
                                }
                            
                                .onAppear {
                                    distanceToEmptyToWidget.updateWidgetDTE( to: viewModel.distanceToEmpty, and: viewModel.distanceToEmptySinceReset )
                                    obdDebug("ContentView Instance address:, \(ObjectIdentifier(ContentView.self))")
                                    obdDebug("ContentView viewModel Instance address:, \(ObjectIdentifier(viewModel))")
                                }
                        } // end of HStack
                        
                        
                        // Text("Distance to Empty Since Fill Base: \(viewModel.distanceToEmpty,  format: .number.precision(.fractionLength(2)))  ")
                        Text("Distance to Empty Since Fill: \(displayRangeSF,  format: .number.precision(.fractionLength(2)))  ")
                            .foregroundStyle(!viewModel.useUserFE ? .black : .blue)
                        
                        
                        if viewModel.useUserFE {
                            Text("Fuel Economy From Settings:  \(viewModel.userEnteredFE,   format: .number.precision(.fractionLength(2)))  ")
                                .foregroundStyle(!viewModel.useUserFE ? .black : .blue)
                        }
                        
                        
                        Text("\(displayEconomy) Since Fill: \((displayECSF),     format: .number.precision(.fractionLength(2)))  ")
                        Text("\(displayEconomy) Since Reset: \((displayECRST),   format: .number.precision(.fractionLength(2)))  ")
                        Text("Traveled Dist Since Reset: \((displayTotDist),     format: .number.precision(.fractionLength(2)))  ")
                        
                        
                        
                        
                        Section() {
                            Spacer()
                            Spacer()
                            VStack(spacing: 20) {
                                Text("DTE since reset: ")
                                    .multilineTextAlignment(.trailing)
                                    .textFieldStyle(.roundedBorder)
                                    .bold()
                                    .cornerRadius(10)
                                    .foregroundStyle(.black)
                                    .font(.largeTitle)
                            }
                            
                            VStack(spacing: 20) {
                                Text("\((displayRemainRST),  format: .number.precision(.fractionLength(2)))  ")
                                    .multilineTextAlignment(.trailing)
                                    .textFieldStyle(.roundedBorder)
                                    .bold()
                                    .cornerRadius(10)
                                    .foregroundStyle(.black)
                                    .font(.largeTitle)
                            }
                            Spacer()
                            Spacer()
                        }
                        
                    }
                    
                    
                    // Action Buttons
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    
                    
                    
                    .listRowSeparator(.hidden)
                    
                    let poller = DataPoller(viewModel: viewModel)
                    // let poller = DataPoller()
                    
                    
                    
                    VStack(spacing: 5) {
                        Button("Connect OBD-II") {
                            viewModel.connectOBDII()
                        }
                        .buttonStyle(.bordered)
                        .bold()
                        .foregroundColor(.black)
                        
                        Button("Disconnect OBD-II") {
                            viewModel.disconnectOBDII()
                        }
                        
                        
                        .buttonStyle(.bordered)
                        .font(.headline)
                        .bold()
                        .foregroundColor(.black)
                        
                        Button(action: {
                            if viewModel.isActive {
                                viewModel.pollerTask?.cancel()
                                viewModel.stopPolling()
                                // viewModel.stopContinuousUpdates()
                                viewModel.isActive = false
                                viewModel.isPolling = false
                            } else {
                                viewModel.isActive = true
                                viewModel.pollerTask = Task {
                                    viewModel.isPolling = true
                                    await poller.startPolling(interval: UInt64(viewModel.pollingInterval), isPolling: viewModel.isPolling)
                                }
                            }
                        })  // end Button(action
                      {
                        Text(viewModel.isActive ? StopbuttonText : StartbuttonText )
                      }
                      .buttonStyle(.bordered)
                      .bold()
                      .foregroundColor(.black)
                      .frame(maxWidth: .infinity)
                      .multilineTextAlignment(.center)
                      .listRowSeparator(.hidden)
                        
                    }
                    
                    Text("All calculated fields are approximations")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .listRowSeparator(.hidden)
                    
                    
                }
                
                
//
                .onAppear {
                //  Moved initial widget update safely out of the ViewBuilder body
                if ViewModel.shared.connectionState != .connectedToVehicle {
                    distanceToEmptyToWidget.updateWidgetDTE(to: viewModel.distanceToEmpty,
                                                            and: viewModel.distanceToEmptySinceReset)
                    }
                           }
                
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Menu {
                            NavigationLink(destination: SettingsView() ) {
                                Label("Settings", systemImage: "gearshape")
                            }
                            NavigationLink(destination: LocalizationSetup() ) {
                                Label("Localization Setup", systemImage: "globe")
                            }
                            NavigationLink(destination: InfoView() ) {
                                Label("Info", systemImage: "info.circle")
                            }
                            NavigationLink(destination: LegalView() ) {
                                Label("Legal", systemImage: "scroll")
                            }
                            NavigationLink(destination: AboutView() ) {
                                Label("About", systemImage: "star")
                            }
                            Button(action: {
                                SetFromUserRestore(viewModel.autoResumeOBDII) // only value is false until this feature enabled
                                viewModel.disconnectOBDII()
                                //                                pollerTask?.cancel()
                                //                                viewModel.stopPolling()
                                //                                viewModel.stopConnection()
                                obdService.resetComms()
                                viewModel.clearAllMemoryAndInstance()
                                bluetoothManager.hardResetBluetoothStack()
                                ViewModel.shared.connectionState = .disconnected
                                restartApp()
                                viewModel.resetService()
                            }) {
                                Label("Restart App", systemImage: "arrow.clockwise")
                            }
                        } label: {
                            Image(systemName: "line.3.horizontal")
                        }
                    }
                }
            }
        }
        
    }
            
            
            //====================================================== start
            //=============User entered fuel economy functions
            private func commitCurrentDTE() {
                // Handle localized decimal separators safely
                let sanitizedFE = inputString.replacingOccurrences(of: ",", with: ".")
                
                guard let typedValue = Double(sanitizedFE) else {
                    formatDoubleToStringCurrentDTE(currentDTE)
                    return
                }
                
                let clampedValue = typedValue
                // currentDTE = typedValue
                
                if currentDTE != clampedValue {
                    currentDTE = clampedValue
                }
                
                formatDoubleToStringCurrentDTE(clampedValue)
                //  formatDoubleToStringCurrentDTE(currentDTE)
                // isFieldFocused = false
            }
            
            private func formatDoubleToStringCurrentDTE(_ value: Double) {
                let formatted = String(format: "%.1f", value)
                if inputString != formatted {
                    inputString = formatted
                }
                //       if value.truncatingRemainder(dividingBy: 1) == 0 {
                //           inputString = String(format: "%.1f", value)
                //       } else {
                //           inputString = String(format: "%.1f", value)
                //       }
            }
            //=============User entered fuel economy functions
            //====================================================== end
        }
        
    
//
//####################################    Polling Routine to poll OBD2 Device for Data
//
// MARK: - Data Poller

actor DataPoller {
      
//private var isPolling = false
    
// 4. Fixed: Accept the active View Model into the Actor rather than creating a dead instance
//   static let  shared = ViewModel()
   
   let viewModel: ViewModel
   init(viewModel: ViewModel) {
        self.viewModel = viewModel
        }

    func startPolling(interval: UInt64, isPolling: Bool) async {
        obdDebug(" === Trace === In DataPoller func  StartPolling")
        
        var isPollingLocal = await viewModel.isPolling
        
       obdDebug("Polling Change, isPolling value:  \(isPolling)")
        
        while isPollingLocal {
            
            // See what this returns....
            await viewModel.getStatus()
            
            
            
            // Fetching updates from OBD (only while connected)
            if await ViewModel.shared.connectionState != .connectedToVehicle {
                obdDebug("Polling Change, Adapter not connected Break hit! isPolling value:  \(isPolling)")
                await MainActor.run {viewModel.isActive = false}
                break
//                do {  //TODO: not currently used ok to remove
//                    try await Task.sleep(nanoseconds: interval * 1_000_000_000)
//                } catch {
//                    obdDebug("Polling Break hit")
//                        // Task cancelled
//                }
            }
           

            
            isPollingLocal = await viewModel.isPolling
            obdDebug("Polling Change, isPolling value:  \(isPolling)")
            
            let fuelLevel1: Result<DecodeResult, DecodeError> =  await viewModel.fetchOBDDatafuelLevel()
            switch fuelLevel1 {
                case .success(let fuelLevel):
                    obdDebug("In polling fuelLevel:  \(fuelLevel)")
                    obdDebug("In polling fuelLevel:  \(fuelLevel1)")
                    
                case .failure(let error):
                    obdDebug("Error decoding OBD data fuelLevel: \(error)")
                    
            }
            
            let fuelRate1: Result<DecodeResult, DecodeError> =  await viewModel.fetchOBDDatafuelRate()
            switch fuelRate1 {
                case .success(let fuelRate):
                    obdDebug("In polling fuelRate:  \(fuelRate)")
                    obdDebug("In polling fuelRate:  \(fuelRate1)")
                    await viewModel.getFuelRate()
                case .failure(let error):
              //      let fuelRate = 0.0
                    obdDebug("Error decoding OBD data fuelRate: \(error)")
                    
            }
             
            let speed1: Result<DecodeResult, DecodeError> =  await viewModel.fetchOBDDataSpeed()
//            var speedDecoded: Double = 0.0
//            switch speed1 {
//                        //                      case .success(let speed):
//                case .success(let speed):
//                    obdDebug("In polling speed:  \(speed)")
//                    obdDebug("In polling speed:  \(speed1)")
//                    speedDecoded = speed.measurementResult?.value ?? 0.0
//                case .failure(let error):
//       //             let speed = 0.0
//                    obdDebug("Error decoding OBD data speed: \(error)")
//                    
//            }
            
            
        // Thread-safe update back to Main actor view model
    //TODO: fix when not real fuel level returned it clears counters (this appears to be fixed needs more testing)
            await MainActor.run {
                
                var speedDecoded: Double = 0.0
                switch speed1 {
                            //                      case .success(let speed):
                    case .success(let speed):
                        obdDebug("In polling speed:  \(speed)")
                        obdDebug("In polling speed:  \(speed1)")
                        speedDecoded = speed.measurementResult?.value ?? 0.0
                    case .failure(let error):
           //             let speed = 0.0
                        obdDebug("Error decoding OBD data speed: \(error)")
                        
                }
                
                viewModel.fuelRateResponse      = fuelRate1
                viewModel.speedResponse         = speed1
                viewModel.fuelLevelResponse     = fuelLevel1
                viewModel.new_ApproximateMPG()
                viewModel.apxnfuelEconomyMPG    = viewModel.napproximateMPG
                viewModel.apxnfuelEconomyMPG_SF = viewModel.napproximateMPG_SF
                
                let fuelLevelx = (try? viewModel.fuelLevelResponse.get())
                let calcGallonsRemaining = (fuelLevelx?.measurementResult?.value ?? 0.0) / 100 * viewModel.fueltankSize
                obdDebug("FuelLevelCalc: \(calcGallonsRemaining) -  Stored fuelLevel: \(viewModel.gallonsRemaining_SF)")
                
                
//                if  (calcGallonsRemaining - 0.5) >  viewModel.gallonsRemaining_SF {
//                    viewModel.ClearSinceFillAccumulator()
//                    }
//                
                
                // checking should we clear "Since Fill"  values when tank is filled
               obdDebug("Speed1: \(speed1) ")
               obdDebug("speedDecoded: \(speedDecoded) ")
                
       //         speedDecoded = 3.66275  (for testing)
                
                switch speedDecoded {
                    case _ where speedDecoded  >= 2.0:    //moving so not filling tank
                        obdDebug("In Switch speedDecoded: \(speedDecoded) ")
                         if viewModel.savedFuelDate < (Date.now - (2 * 60)) {  // older than 2 minutes
                             obdDebug("savedFuelLevel: \(viewModel.savedFuelLevel) fuelLevelx: \((fuelLevelx?.measurementResult?.value ?? 0.0))")
                        //     if speedDecoded == 3.66275 {viewModel.savedFuelLevel = 57}
                             if viewModel.savedFuelLevel < (fuelLevelx?.measurementResult?.value ?? 0.0) { // old fuel level is less than current
                                viewModel.ClearSinceFillAccumulator()
                                viewModel.savedFuelLevel = (fuelLevelx?.measurementResult?.value ?? 0.0) // reset
                                viewModel.savedFuelDate = Date.now
                            }
                        }
                    case _ where speedDecoded  < 2.0:
                        break
                        // Handle speed value <= 2 (do nothing)
                    case  _:
                        break
                }
                
                
                
                // saving fuel level and date save for test when tank filled
                switch fuelLevel1 {
                    case .success( let fuelValue) where fuelValue.measurementResult?.value ?? 0.0  > 0.0:
                        if speedDecoded >= 2.0 {    //moving so not filling tank
                            obdDebug("savedFuelLevel: r \(viewModel.savedFuelLevel) fuelLevelx: r \((fuelLevelx?.measurementResult?.value ?? 0.0))")
                            obdDebug("savedFuelDate:  r \(viewModel.savedFuelDate)  ")
                            if (Date.now - (5 * 60)) > viewModel.savedFuelDate { // longer than 5 minutes since update save value
                                viewModel.savedFuelLevel = (fuelLevelx?.measurementResult?.value ?? 0.0)
                                viewModel.savedFuelDate = Date.now
                            }}
                    case .success:
                      break
                    case .failure:
                       break
                }
                  
                    // 2. Schedule to run every 10 minutes (600 seconds) (see DRTE_Widget Timeline)
        //            timer = Timer.scheduledTimer(withTimeInterval: 600, repeats: true) { _ in
        //                WidgetCenter.shared.reloadAllTimelines()
        //            }
             }
            
            await fetchUpdates()
            
            do {
                try await Task.sleep(nanoseconds: interval * 1_000_000_000)
            } catch {
                obdDebug("Polling Break hit")
                // Task cancelled
            }
        }
}
    
    
    private func fetchUpdates() async {
        obdDebug(" === Trace === In DataPoller func  fetchUpdates")
        obdDebug("Polling server for new data...")
    }
    

}

//
//####################################    Set up short help field for each setting and data fields

struct TouchHelpModifier: ViewModifier {
    let helpText: String
    @State private var isPresented = false
    @State private var dismissTask: Task<Void, Never>? = nil
    
    // Track if the popover is locked open by a long press
    @State private var isLockedOpen = false

    func body(content: Content) -> some View {
        HStack(spacing: 8) {
            content
            
            Image(systemName: "info.circle")
                .foregroundColor(.orange)
                .font(.body)
                // Combine a Tap and LongPress to handle both interactions
                .onTapGesture {
                    handleTap()
                }
                .onLongPressGesture(minimumDuration: 0.5) {
                    handleLongPress()
                }
                // Handle binding dismiss (e.g., clicking outside the popover)
                .popover(isPresented: $isPresented) {
                    Text(helpText)
                        .padding()
                        .presentationCompactAdaptation(.popover)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 280)
                }
                // Reset states if the user dismisses by tapping outside
                .onChange(of: isPresented) { _, newValue in
                    if !newValue {
                        cleanup()
                    }
                }
        }
    }
    
    // MARK: - Helper Methods
    
    private func handleTap() {
        cleanup()
        isPresented = true
        
        // Start the 4-second auto-dismiss timer
        dismissTask = Task {
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            
            // Only dismiss if the task wasn't cancelled AND it wasn't locked open
            if !Task.isCancelled && !isLockedOpen {
                await MainActor.run {
                    isPresented = false
                }
            }
        }
    }
    
    private func handleLongPress() {
        // Cancel the timer so it never auto-dismisses
        dismissTask?.cancel()
        isLockedOpen = true
        isPresented = true
        
        // Provide haptic feedback to let the user know it's locked open
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }
    
    private func cleanup() {
        dismissTask?.cancel()
        dismissTask = nil
        isLockedOpen = false
    }
}

// MARK: - Extension
extension View {
    func touchHelp(_ text: String) -> some View {
        self.modifier(TouchHelpModifier(helpText: text))
    }
}



//
//####################################    Settings Page
//
 struct SettingsView: View {
        @Environment(\.dismiss)                 private var dismiss
        @Environment(\.locale)                  private var currentLocale
        @Environment(ViewModel.self)                    var viewModel

        
    // UI State
        @FocusState private var isFieldFocused:    Bool
        @FocusState private var isFieldFocusedFE:  Bool
        @FocusState private var isFieldFocusedOEM: Bool
        @State      private var inputString:     String = ""
        @State      private var inputStringOEM:  String = ""
        @State      private var inputStringFE:   String = ""
        @State      private var clearFECounters: Bool = false
        @State      private var clearSFCounters: Bool = false
        @State      private var isShowingInfo:   Bool = false
        @State      private var isMenuOpen            = false
        @State              var dummy                 = false
        @State      private var showHelp              = false
        
        
  
        
        
            // Clamping Boundaries
        private var fuelminLevel: Double {
//            viewModel.useMetric ? 37.85 : 10.0 // Adjusted minimum for Liters vs Gallons
            if viewModel.displayUnits == ViewModel.LocalUnits.ltr.rawValue {
                return   37.85 } //if liters
            return 10            // Gallons
        }
        
        private var fuelmaxLevel: Double {
  //         viewModel.useMetric ? 189.27 : 50.0
            if viewModel.displayUnits == ViewModel.LocalUnits.ltr.rawValue {
                return   189.27 } //Liters
            return 50             //Gallons
        }

     var helpSimpleInterface: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpSimpleInterface",
             defaultValue: """
             Don't use OBD2 to calculate distance remaining, use simple math  \
             to generate based on new tank size. 
             """ )
                 resource.locale = currentLocale
                 return resource
         }
     
     var helpUseUniqueID: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpUseUniqueID",
             defaultValue: """
             Use and store a unique ID (not human readable) \
             to be used to check if app data is for connected vehicle. \
             Effective after next OBDII connection.
             """ )
                 resource.locale = currentLocale
                 return resource
         }
     
     var helpGetNHTSInfo: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpGetNHTSInfo",
             defaultValue: """
             Use NHTS API to identify Make, Mode, and Year of vehicle. \
             Works for US only, turn off to stop access to external site. 
             """ )
                 resource.locale = currentLocale
                 return resource
         }
     
     
     
//         let helpAlgorithm = """
//             Algorithm1 uses accumulation over time of speed divided by usage\n
//             Algorithm2 uses distance divided by fuel use. Algorithm2 is \
//             likely more accurate when app is not always connected.
//             """
     var helpUnits: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpUnits",
            defaultValue: """
            Units type selection for display or calculation: (off) for "US MPG" \
            (on) for "L/110K" or "Imperial MPG" for British. 
            """ )
                 resource.locale = currentLocale
                 return resource
         }
     
     var helpPoll: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpPoll",
            defaultValue: """
             Polling interval betwen requests to OBDII adapter, in  \
             general 1 second is good.  
             """ )
                 resource.locale = currentLocale
                 return resource
         }
     

     
     var helpOEMTank: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpOEMTank",
            defaultValue: """
             OEM Fuel Tank size in gallons or liters depending on \
             units switch in Localization Setup. You can lookup size using a VIN decoder \
             like this one\n\nwww.edmunds.com/how-to/how-to-quickly-decode-your-vin.html\n\n\
             This is not an endorsement of this service.
             """ )
                 resource.locale = currentLocale
                 return resource
         }

     var helpTank: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpTank",
            defaultValue: """
             New Fuel Tank size in gallons or liters depending on \
             units switch in Localization Setup.  
             """ )
                 resource.locale = currentLocale
                 return resource
         }

     var helpClearEconomy: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpClearEconomy",
            defaultValue: """
             Clear long term fuel economy counters. This clears the \
             counters used to calculate Large DTE display.  
             You must STOP Polling from main screen before clearing
             """ )
                 resource.locale = currentLocale
                 return resource
         }

     var helpShowEconomy: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpShowEconomy",
            defaultValue: """
             DTE: Distance to empty since reset \
             NFE: Fuel Economy since reset (not localized)\ 
             TotDist: Distance traveled since reset \
             TotFuelused: amount of fuel used since reset \
             NewFE: calculated fuel economy since reset using new aglorithm 
             """ )
                 resource.locale = currentLocale
                 return resource
         }

     var helpClearRefill: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpClearRefill",
            defaultValue: """
             Clear accumulaters since last tank refill. These clear \
             automatically if tank fuel fill percentage increases.
             You must STOP Polling from main screen before clearing
             """ )
                 resource.locale = currentLocale
                 return resource
         }

     var helpShowRefill: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpShowRefill",
            defaultValue: """
             SFL: SavedFuelLevel used for clearing counts on fill \
             SFD: SavedFuelDate date and time fuel level saved \
             DTE: Distance to empty \
             TotDist: distance \
             since tank fill (or reset) TotFuelused: amount \
             of fuel used since fill \
             NFE: calculated fuel economy
             """ )
                 resource.locale = currentLocale
                 return resource
         }

     var helpResume: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpResume",
            defaultValue: """
             Autoresume session should automatically reconnect OBDII \
             adapter. It is not currently working and may be implemented \
             in a future release. 
             """ )
                 resource.locale = currentLocale
                 return resource
         }

     var helpOverrideFE: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpOverrideFE",
            defaultValue: """
             Use entered average fuel economy to calculate \
             DTE. When enable fields using this will be hilighted in blue.
             """ )
                 resource.locale = currentLocale
                 return resource
         }

     var helpOverrideValue: LocalizedStringResource {
         var resource = LocalizedStringResource(
             "helpOverrideValue",
            defaultValue: """
             Enter average fuel economy value from your trip odometer \
             used to manually calculate DTE rather than using OBDII counters.
             """ )
                 resource.locale = currentLocale
                 return resource
         }

    
        
        var body: some View {
            
            @Bindable var viewModel = viewModel
            
            
            
            NavigationStack { // Provides proper top/bottom spacing for Forms
                Form {
                    
                    Section(header: Text("Units & Performance")) {
                        VStack(alignment: .leading, spacing: 8) {
                            
                            // 1. Picker: Shrink text with .font(), no scaleEffect needed
                            Picker("Polling Interval in Seconds", selection: $viewModel.pollingInterval) {
                                ForEach([1, 2, 5, 7, 11, 15, 25, 60], id: \.self) { number in
                                    Text("\(number)s").tag(number)
                                }
                            }
                            .pickerStyle(.menu)
                            .touchHelp(String(localized: helpPoll))
                            
                            // 2. Toggles: Separate the Text from the Switch so only the switch scales
                            HStack {
                                Text("Simple Interface (No OBDII)")
                                Spacer()
                                Toggle("", isOn: $viewModel.useSimpleInterface)
                                    .labelsHidden()
                                    .scaleEffect(0.8, anchor: .trailing) // Anchors right edge so it stays flush
                            }
                            .touchHelp(String(localized: helpSimpleInterface))
                            
                            HStack {
                                Text("Use Unique VehicleID")
                                Spacer()
                                Toggle("", isOn: $viewModel.useUniqueID)
                                    .labelsHidden()
                                    .scaleEffect(0.8, anchor: .trailing)
                                    .onChange(of: viewModel.useUniqueID) { _, clearUniqueID in
                                        if !clearUniqueID {
                                            viewModel.obTelemetryID = "NotSet"
                                            viewModel.mismatchID = ""
                                        }
                                    }
                            }
                            .touchHelp(String(localized: helpUseUniqueID))
                            
                            HStack {
                                Text("Use NHTS Vehicle Info")
                                Spacer()
                                Toggle("", isOn: $viewModel.getNHTSInfo)
                                    .labelsHidden()
                                    .scaleEffect(0.8, anchor: .trailing)
                            }
                            .touchHelp(String(localized: helpGetNHTSInfo))
                        }
                      //  .font(.subheadline)
                    }

                    
                    Section(header: Text("Fuel Configuration")) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack (spacing: 2) {
                                Text("OEM Fuel Tank Size:")
                                //  Spacer()
                                TextField("OEM Size", text: $inputStringOEM)
                                    .focused($isFieldFocusedOEM)
                                    .multilineTextAlignment(.trailing)
                                    .textFieldStyle(.roundedBorder)
                                    .keyboardType(.decimalPad)
                                    .touchHelp(String(localized:helpOEMTank))
                                    .onChange(of: isFieldFocusedOEM) { _, isFocusedOEM in
                                        if !isFocusedOEM {
                                            commitAndClampValueOEM()
                                        }
                                        
                                    }
                                
                            }
                            .listRowSeparator(.hidden)
                            
                            HStack (spacing: 2) {
                                Text("New Fuel Tank Size:")
                                // Spacer()
                                TextField("New Size", text: $inputString)
                                    .focused($isFieldFocused)
                                    .multilineTextAlignment(.trailing)
                                    .textFieldStyle(.roundedBorder)
                                    .keyboardType(.decimalPad)
                                    .touchHelp(String(localized:helpTank))
                                    .onChange(of: isFieldFocused) { _, isFocused in
                                        if !isFocused {
                                            commitAndClampValue()
                                        }
                                    }
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                   Text("Override calculated Fuel Economy")
                                   Spacer()
                                   Toggle("", isOn: $viewModel.useUserFE)
                                      .foregroundStyle(!viewModel.useUserFE ? .black : .blue)
                                      .tint(viewModel.useUserFE  ? .green : .gray)
                                      .labelsHidden()
                                      .scaleEffect(0.8, anchor: .trailing)
                                     }
                                      .touchHelp(String(localized:helpOverrideFE))
                                HStack {
                                    Text("Fuel Economy Value:")
                                        .foregroundStyle(!viewModel.useUserFE ? .black : .blue)
                                    TextField("usage per distance", text: $inputStringFE)
                                     //   .buttonStyle(.plain)
                                        .keyboardType(.decimalPad)
                                        .focused($isFieldFocusedFE)
                                        .multilineTextAlignment(.trailing)
                                        .textFieldStyle(.roundedBorder)
                                        .onChange(of: isFieldFocusedFE) { _, isFocusedFE in
                                            if !isFocusedFE {
                                                commitAndClampValueFE()
                                            }
                                        }
                                    .touchHelp(String(localized:helpOverrideValue))
                                    }
                              }
                            
                            
                        }
                        

                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                          Text("Clear/Reset Fuel Economy Accumulators")
                          Spacer()
                          Toggle("", isOn: $clearFECounters)
                            .tint(clearFECounters  ? .green : .gray)
                            .toggleStyle(.switch)
                            .disabled(viewModel.isPolling)
                            .labelsHidden()
                            .scaleEffect(0.8, anchor: .trailing)
                          }
                            .touchHelp(String(localized:helpClearEconomy))
                        
                        Text("Polling: \(String(viewModel.isPolling))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
//                            .touchHelp(String(localized:helpShowEconomy))
                        
                        Text("DTE: \(viewModel.distanceToEmptySinceReset, format: .number.precision(.fractionLength(2)))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .touchHelp(String(localized:helpShowEconomy))
                        
                        
                        Text("""
                             NFE: TotDist: \(viewModel.totalDistanceMiles, format: .number.precision(.fractionLength(2)))  | \
                             ToTFuelused: \(viewModel.totalFuelGallons, format: .number.precision(.fractionLength(2))) | \
                             NewFE: \(viewModel.apxnfuelEconomyMPG, format: .number.precision(.fractionLength(2))) 
                             """)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .onChange(of: clearFECounters) { _, isToClear in
                                if isToClear {
                                    viewModel.totalDistanceMiles        = 0.0
                                    viewModel.totalFuelGallons          = 0.0
                                    viewModel.apxnfuelEconomyMPG        = 0.0
                                    clearFECounters = false
                                }
                            }
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                        Text("Clear Accumulators Since Tank Fill")
                        Spacer()
                        Toggle("", isOn: $clearSFCounters)
                            .tint(clearSFCounters  ? .green : .gray)
                            .toggleStyle(.switch)
                            .disabled(viewModel.isPolling)
                            .labelsHidden()
                            .scaleEffect(0.8, anchor: .trailing)
                          }
                            .touchHelp(String(localized:helpClearRefill))
                        
                        Text("SFL: \(viewModel.savedFuelLevel, format: .number.precision(.fractionLength(2)))   | ")
                              .font(.caption)
                              .foregroundStyle(.secondary)
                              .touchHelp(String(localized:helpShowRefill))
                        
                        Text("SFD: \(viewModel.savedFuelDate, format: .dateTime.month(.defaultDigits).day().hour(.twoDigits(amPM: .omitted)).minute())")
                              .font(.caption)
                              .foregroundStyle(.secondary)
                        Text("DTE: \(viewModel.distanceToEmpty_SF, format: .number.precision(.fractionLength(2))) | TotDist: \(viewModel.totalDistanceMiles_SF, format: .number.precision(.fractionLength(2))) ")
                              .font(.caption)
                              .foregroundStyle(.secondary)
                        Text("ToTFuelused: \(viewModel.totalFuelGallons_SF, format: .number.precision(.fractionLength(2))) NewFE: \(viewModel.apxnfuelEconomyMPG_SF, format: .number.precision(.fractionLength(2))) ")
                              .font(.caption)
                              .foregroundStyle(.secondary)
                            .onChange(of: clearSFCounters) { _, isToClear in
                                if isToClear  {
                                    obdDebug("In Clear Accumulators:   dtesf: \(viewModel.distanceToEmpty_SF)   ")
                                    viewModel.ClearSinceFillAccumulator()   //clear accumulators
                                    clearSFCounters = false
                                
                                }
                            }
                    }
                

                  
  //                  VStack(alignment: .leading, spacing: 4) {

                    

                            
                    
              }
                .navigationTitle("Settings")
                .navigationBarBackButtonHidden(true)
                // Keep the bar empty so it doesn't collide with your custom title
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarBackButtonHidden(true)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: { dismiss() }) {
                            Image(systemName: "chevron.backward")
                            //Text("Close")
                        }
                    }
                    
                }
                .scrollDismissesKeyboard(.interactively)
                // Push cursor to right of input field
                .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { notification in
                        guard let textField = notification.object as? UITextField else { return }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            let end = textField.endOfDocument
                            textField.selectedTextRange = textField.textRange(from: end, to: end)
                        }
                    }
            }
    
#if DEBUG
            .onAppear {
//                print("Standard: \(UserDefaults.standard.dictionaryRepresentation())" )
//                print("URL W/Path: \(URL.libraryDirectory.appending(path: "Preferences").path()) ")
//                
//                if let libraryURL = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first,
//                   let bundleID = Bundle.main.bundleIdentifier {
//                    let plistURL = libraryURL
//                        .appendingPathComponent("Preferences")
//                        .appendingPathComponent("\(bundleID).plist")
//                    
//                    print("UserDefaults path: \(plistURL.path)")
//                    print("Bundled localizations:", Bundle.main.localizations)
                    if let bundleID = Bundle.main.bundleIdentifier,
                       let domain = UserDefaults.standard.persistentDomain(forName: bundleID) {
                        for (key, value) in domain {
                            print("\(key): \(value)")
                        }
                    }

                }

            
#endif
            
            .onAppear {
                formatDoubleToString(viewModel.fueltankSize)
                formatDoubleToStringOEM(viewModel.fueltankSizeOEM)
                formatDoubleToStringFE(viewModel.userEnteredFE)
                      }
                
            .onDisappear {
                commitAndClampValueOEM()
                commitAndClampValueFE()
                commitAndClampValue()
                         }
        }
        
        
        
        
  //====================================================== Start
  //=============User entered fuel tank size functions
        private func commitAndClampValue() {
                // Handle localized decimal separators safely
            let sanitized = inputString.replacingOccurrences(of: ",", with: ".")
            
            guard let typedValue = Double(sanitized) else {
                formatDoubleToString(viewModel.fueltankSize)
                return
            }
            
            // Clamp between metric/imperial limits
            let clampedValue = min(max(typedValue, fuelminLevel), fuelmaxLevel)
            formatDoubleToString(clampedValue)
            
            // Only write to @AppStorage if the value actually changed (avoids needless view redraws)
            if viewModel.fueltankSize != clampedValue {
                viewModel.fueltankSize = clampedValue
            }
            
        }
     
         private func formatDoubleToString(_ value: Double) {
             let formatted = String(format: "%.1f", value)
             if inputString != formatted {
                 inputString = formatted
             }
         }

//=============================================
     
     private func commitAndClampValueOEM() {
             // Handle localized decimal separators safely
         let sanitized = inputStringOEM.replacingOccurrences(of: ",", with: ".")
         
         guard let typedValue = Double(sanitized) else {
             formatDoubleToStringOEM(viewModel.fueltankSizeOEM)
             return
         }
         
         // Clamp between metric/imperial limits
         let clampedValue = min(max(typedValue, fuelminLevel), fuelmaxLevel)
         formatDoubleToStringOEM(clampedValue)
         
         // Only write to @AppStorage if the value actually changed (avoids needless view redraws)
         if viewModel.fueltankSizeOEM != clampedValue {
             viewModel.fueltankSizeOEM = clampedValue
            }
     }

     private func formatDoubleToStringOEM(_ value: Double) {
         let formatted = String(format: "%.1f", value)
         if inputStringOEM != formatted {
             inputStringOEM = formatted
         }
     }

     
  //=============User entered fuel tank size functions
  //====================================================== end
     
  
  //====================================================== start
  //=============User entered fuel economy functions
     private func commitAndClampValueFE() {
             // Handle localized decimal separators safely
         let sanitizedFE = inputStringFE.replacingOccurrences(of: ",", with: ".")
         
         guard let typedValueFE = Double(sanitizedFE) else {
             formatDoubleToStringFE(viewModel.userEnteredFE)
             return
         }

         let clampedValue = typedValueFE
         formatDoubleToStringFE(clampedValue)
         
         if viewModel.userEnteredFE != clampedValue {
            viewModel.userEnteredFE  = clampedValue
            }
         
         
     }
     
     private func formatDoubleToStringFE(_ value: Double) {
         let formatted = String(format: "%.1f", value)
         if inputStringFE != formatted {
             inputStringFE = formatted
         }
         
     }
  //=============User entered fuel economy functions
  //====================================================== end
     
    }


//
//####################################   Localization Setup for user pick
//

struct AppLocaleOption: Identifiable, Hashable {
    let id: String // e.g., "en-US", "es", "fr-CA"
    let displayName: String
    
    init(identifier: String) {
        self.id = identifier
        let targetLocale = Locale(identifier: identifier)
        // Displays the language/region in its own native script (e.g., "Español (México)")
        let name = targetLocale.localizedString(forIdentifier: identifier) ?? identifier
        self.displayName = name.capitalized(with: targetLocale)
    }
    
    static var availableOptions: [AppLocaleOption] {
        Bundle.main.localizations
            .filter { $0 != "Base" }
            .map { AppLocaleOption(identifier: $0) }
            .sorted { $0.displayName < $1.displayName }
    }
}


struct LocaleSelectionHelper {
    // 1. Implemented UI Languages from your Bundle
    static var availableLanguages: [(id: String, name: String)] {
        let languageCodes = Bundle.main.localizations
            .filter { $0 != "Base" }
            .compactMap { Locale(identifier: $0).language.languageCode?.identifier }
        
        // Remove duplicates (e.g., if you have both en-US and en-GB)
        let uniqueCodes = Array(Set(languageCodes))
        
        return uniqueCodes.map { code in
            let locale = Locale(identifier: code)
            let name = locale.localizedString(forLanguageCode: code)?.capitalized(with: locale) ?? code
            return (id: code, name: name)
        }
        .sorted { $0.name < $1.name }
    }
    
    // 2. All Standard Regions (or filter this array to regions you want to support)
    static func availableRegions(displayLocale: Locale = .current) -> [(id: String, name: String)] {
        Locale.Region.isoRegions
            .filter { $0.subRegions.isEmpty } // Excludes macro-regions like "World" or "Europe"
            .compactMap { region in
                guard let name = displayLocale.localizedString(forRegionCode: region.identifier) else { return nil }
                return (id: region.identifier, name: name)
            }
            .sorted { $0.name < $1.name }
    }
}


//
//####################################   Localization Setup
//

struct LocalizationSetup: View {
    
    @Environment(ViewModel.self)        var viewModel
    @Environment(\.dismiss)     private var dismiss
    @Environment(\.locale)      private var currentLocale
    
    @State                      private var isShowingInfo:    Bool = false
    @State                      private var navigateToDetail       = false
    
    @AppStorage("selectedLocaleIdentifier") private var selectedLocaleID: String = ""
    @AppStorage("selectedLanguageCode")     private var languageCode: String = ""
    @AppStorage("selectedRegionCode")       private var regionCode: String = ""
    
    private let languages = LocaleSelectionHelper.availableLanguages
    private let options   = AppLocaleOption.availableOptions
    
    var body: some View {
        @Bindable var viewModel = viewModel
        
     //   let unitsSelection: ViewModel.LocalUnits
        
        
        NavigationStack { // Provides proper top/bottom spacing for Forms
            
            
                
        Form {
            
        Section("App Language") {
            Picker("Language", selection: $languageCode) {
                Text("System Default").tag("")
                ForEach(languages, id: \.id) { lang in
                    Text(lang.name).tag(lang.id)
                }
            }
            .buttonStyle(.bordered)
            .font(.headline)
            .bold()
            .foregroundColor(.black)
        }
        
        Section("Formatting Region") {
            Picker("Region", selection: $regionCode) {
                Text("System Default").tag("")
                // Region names automatically translate when the app language changes
                ForEach(LocaleSelectionHelper.availableRegions(displayLocale: currentLocale), id: \.id) { region in
                    Text(region.name).tag(region.id)
                }
            }
            .buttonStyle(.bordered)
            .font(.headline)
            .bold()
            .foregroundColor(.black)
        }
        
        Section("Format Preview") {
            LabeledContent("Date",value: Date.now.formatted(
                        Date.FormatStyle(date: .numeric, time: .shortened).locale(currentLocale) ) )
            LabeledContent("Number",value: (12345.67).formatted(
                           FloatingPointFormatStyle<Double>() .locale(currentLocale) ) )
               }
               
                
//        Form {
                
                
               // let unitsSelection.raw = viewModel.displayUnits
                Picker("Units", selection: $viewModel.displayUnits) {
                    ForEach(ViewModel.LocalUnits.allCases) { unit in
                        Text("\(unit.localizedName) \(unit.unitsInt) ")
                            .tag(unit.unitsInt)
 
                    }
                  }
                .pickerStyle(.menu)


                
              //  .touchHelp("\(helpPoll)")

                // Keep the bar empty so it doesn't collide with your custom title
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarBackButtonHidden(true)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: { dismiss() }) {
                            Image(systemName: "chevron.backward")
                            //Text("Close")
                        }
                    }
                }

                .buttonStyle(.bordered)
                .font(.headline)
                .bold()
                .foregroundColor(.black)
            }
        }
    }
}

//
//####################################    Info Page
//
struct InfoView: View {
    @Environment(\.dismiss)     private var dismiss
    @Environment(\.locale)      private var currentLocale
    
    
    @State                      private var isShowingInfo:    Bool = false
 
//    let generalInfoI: String = {
//    return """
//    localized: """
//    let generalInfoI: String = String(
    
    var generalInfoResource: LocalizedStringResource {
        var resource = LocalizedStringResource(
            "general_info_instructions",
            defaultValue: """
        The DRTE_Helper ("Distance Remaining To Empty") IOS App is used to calculate the \
        "Distance To Empty" on MB Sprinter™ vans with \
        non OEM fuel tank. The calculations rely \
        on OBDII readings "Fuel Level", "Vehicle Speed", \
        and "Engine Fuel Usage Rate." The \
        DRTE is calculated by using the speed and fuel \
        usage rate to calculate an average "MPG/LP100K" "Fuel Economy Rate." \
        The percentage of fuel remaining in the tank is multiplied by \
        the fuel tank size to get the volume of fuel \
        remaining in the tank. The available volume units are \
        multiplied by the average fuel economy rate to get the DRTE. \
        The fuel tank size is a constant and the "Fuel Level" \
        is accurate any time there is an OBDII App connection. The \
        average more accurate fuel economy reading  depends upon the App being actively \
        connected during driving. To get a "Point in Time" \
        estimate you should enter the average fuel economy rate (MPG/LP100K) returned on the \
        trip vehicle odometer and enable the setting for manual MPG/LP100K.\n\n\
        Pull down keyboard to dismiss and cause data entry field to be recorded.\n\n\
        Long press info circles to keep open, short press to auto dismiss.\n\n\
        There is an option in settings for a simplified use \
        which allows you to enter the range \
        from the vehicle trip settings, no OBDII needed.\n\n\
        I looked into extracting the range as reported from "mercedes.me" but it is \
        a cost item from "Mercedes™" which is financially prohibitive for this app.\n\n\
        The Widget will update about every 10 minutes depending on IOS widget budget, \
        I've put a manual refresh button. IOS will limit to 40-70 refreshes daily. \
        Widget can be added to CarPlay settings, refresh arrow and Connect/Disconnect \
        are not available when vehicle is in motion. \n
        """ )
            resource.locale = currentLocale
            return resource
    }

    
    
    let generalInfoM: String = { //Metric info
    return """
    """
    }()
    
    //    let generalInfoOBD2: String = { //Metric info
    //    return """
    var generalInfoOBD2: LocalizedStringResource {
        var resource = LocalizedStringResource(
            "general_info_OBD2",
            defaultValue: """
    These OBD2 adapters have been tested and shown to work. \
    This is not an endorsement of any particuler OBD2 adapter.\n\
    
    vLinker MC+  BLE+Bluetooth\n\
    VEEPeak OBD-II Scan Tool\n\
    
    These adapters are not currently working.\n\
    DA 100 \n\
    
    Connection Issues:\n Connection failure may be the result \
    of an unsupported OBDII adapter or a hung adapter (especially \
    if it has connected previously). If you have a known working adapter \
    and it won't connect try "Restart App" from settings or \
    force quit the app and retry.
    
    
    """)
        resource.locale = currentLocale
        return resource
}
    
    
    
    
    
    var body: some View {
        NavigationStack { // Provides proper top/bottom spacing for Forms
            Form {
                
                Text("DRTE_Helper App Info")
                    .font(.system(size: 20, weight: .bold)) // Matches iOS Large Title size
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 10)
                    .listRowSeparator(.hidden)
                    
                
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 10) {
// Custom Centered Large Title
//                        Text("About This App")
//                            .font(.system(size: 34, weight: .bold)) // Matches iOS Large Title size
//                            .frame(maxWidth: .infinity, alignment: .center)
//                            .padding(.top, 10)
//                        
                        // Your content goes here
                        ForEach(1...9, id: \.self) { index in
                            if index == 1 {
                                Text(generalInfoResource)
                                    .font(.caption)
                                    .frame(maxWidth: .infinity)
                                    .multilineTextAlignment(.leading)
                                    .padding()
                                    .background(Color(.systemGray6))
                                .cornerRadius(8)}
                            if index == 3 {
                                Text(generalInfoOBD2)
                                    .font(.caption)
                                    .frame(maxWidth: .infinity)
                                    .multilineTextAlignment(.leading)
                                    .padding()
                                    .background(Color(.systemGray6))
                                .cornerRadius(8)}
                        }
                    }
                    .padding(.horizontal)
                }
                // Keep the bar empty so it doesn't collide with your custom title
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarBackButtonHidden(true)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: { dismiss() }) {
                            Image(systemName: "chevron.backward")
                            //Text("Close")
                        }
                    }
                }
                

                
            }
        }
    }
}



//
//####################################    About Page
//
struct AboutView: View {
    @Environment(\.dismiss)     private var dismiss
    @Environment(\.locale)      private var currentLocale
    @Environment(ViewModel.self)        var viewModel
    
    @State      private  var isShowingInfo:    Bool = false
    @State               var aboutInfo1:       AttributedString = ""
    @State      private  var vinInfo: VINInfo?
    @State      private  var vehicleInfo:      String = "OBDII Adapter Information Available When Connected"
//    @State      private  var vehicleID:        String = " "
//    @State     private  var obTelemetryID:   String = ""
//    @State     private  var rawTelemetryID:   String = ""
//    @State     private  var ELM27_Type:   String = ""
//    @State     private  var passing_VIN:   String = ""
//    @State     private  var OBDII_Info:   String = ""
//    @State     private  var ELM27_Proto:  String = ""
//    @State     private  var vehicleMake:  String = "Missing"
//    @State     private  var vehicleYear:  String = "Missing"
//    @State     private  var vehicleModel: String = "Missing"
//    @State     private  var vehicleCyl:   String = "Missing"
 //   lazy       private  var rawTelemetryID:   String = viewModel.capturedVIN
    
    

    
    var changeLog: LocalizedStringResource {
        var resource = LocalizedStringResource(
            "About_ChangeLog",
            defaultValue: """
     
     Public Link to Join via TestFlight:
     https://testflight.apple.com/join/Csx3uT1y
     
     Change Log:
            Initial Release \n
     Build 5:
            Made default polling interval 1 second from 5\n
     Build 6:
            Modify Fuel Economy calculations to more closely reflect vechicle caclulations\n
     Build 7:
            Rework clear accumulators
            Modify Polling to not corrupt connections status
            Modify fuel economy algorithms to be somewhat more accurate
            Change default polling interval back to 5 seconds
            Lock out clear accumulator toggles when app actively polling\n
     Build 8:
            Fix refill tank clearing logic\n
     Build 9:
            More fuel economy algorithms tweaks & testing
            Add new FuelEconomy algorithm based on time & distance\n
     Build 10:
            Change default polling interval back to 1 second
            More complete implementation & testing of new FuelEconomy algorithm (2)\n
     Build 11:
            Rework internal code for newer Swift and performance optimazation\n
     Build 12:
            Add switch to select display data from algorithm 1 or 2
            Algorithm 2 will be more accurate when app is only occasionally connected to OBD2.\n
     Build 13:
            Add support for Widget\n
     Build 14:
            Update Widget workings and significant updating of internals \ 
     to accomodate widget updating and refresh\n 
     Build 15:
            Replaced useMetric switch with localization  
            Removed old FuelEconomy calculation algorithm
            Initial setup for language localization
            Code metric unit conversion\n 
     Build 16:
            Complete localization and add translations
            Support EN,FR,PT,ES translations
            Update to version 1.0.0 and release
            Use support email on support-drte@devadu.com\n
     Build 17:
            Added Privacy Policy\n
     Build 18:
            Add info about OBD2 connection retry
            Change decimal field input cursor position\n 
     Build 19:
            Rewrite logic when tank is filled to reset accumulators
            Clean up widget refresh timing
            Add OBDII Adapter derived information to About screen
            Changed to dynamic CAN/ISO protocol detection for ELM327
            Revise and test Restart App for hung adapter, seems to work better now
            Added check for a physical vehicleID to match app data vehicleID
            Updated Privacy information to indicate storage of vehicleID in app
            Added setting to not store vehicleID in app which eliminates verification check
            Added lookup of vehicle via VIN using NHTS API (US Vehicles)
            Removed setting for auto OBD2 reconnect\n
     Build 20:
            Refresh translations\n
      
     
     
     
     """)
        resource.locale = currentLocale
        return resource
}
    
var privacyPolicy: LocalizedStringResource {
    var resource = LocalizedStringResource(
        "privacyPolicy",
    defaultValue: """
    Privacy Policy & Support for: DRTE_Helper

    Effective Date: December 18, 2026
    Privacy Policy

    DRTE_Helper - ("we," "our," or "us") is developed by Steve Richards. We respect your privacy and are committed to protecting it.

    Data Collection: DRTE_Helper does not collect, store, transmit, or share any personal information, usage data, analytics, or device identifiers. Any information or settings you create within the app remain stored locally on your device and are never accessible to us.
    This app does make use of and store a unique vehicle ID which is used to verify the app data is from the current vehicle. You can turn this feature off in Settings in which case this check will not be made and nothing will be stored to uniquely identify the vehicle.
  
    Third-Party Services: This app does not use third-party analytics, advertising networks, or tracking SDKs. This app does make use of "https://vpic.nhtsa.dot.gov/" to get vehicle Make, Model, and  ModelYear based on vehicle VIN. You can disable this access in Settings.
  
  

    Children’s Privacy: Because we do not collect any data, we do not knowingly collect personal information from anyone, including children under the age of 13.

    Changes to This Policy: If we ever update this privacy policy, we will post the revised version on this page with an updated effective date.
    
    App Support & Contact:

    If you have questions about this privacy policy, encounter a bug, or need support with DRTE_Helper, please contact us at:

        Email: drte-support@devadu.com
        Developer: Steve Richards
  
        Https://github.com/strichards/DRTE_Helper
  
  """)
         resource.locale = currentLocale
         return resource
 }
    
    
    
    
    
    
    var appInfo = "App Information:"
    
    var vehicleID: String {
        """
        VIN->CODED: \(viewModel.obTelemetryID)
        VIN->DCODE: \(viewModel.rawTelemetryID)
        MisMatch Indication: \(viewModel.mismatchID)
        """
    }
    

    public  var aboutInfo = AttributedString("""
                App Name: \(Bundle.main.appName)
                Version: \(Bundle.main.appVersion) (\(Bundle.main.appBuild))
                Author:  \(CopyrightName)
                Build Date: \(BuildDate)
                Swift Version: \(Bundle.main.infoValue(forKey: "SwiftVersion"))
                Minimum Target: \(DEPLOYMENT_TARGET)
                Copyright (c) \(CopyrightYear) \(CopyrightName)
                
            """)
    //     }()
    
    
    
    // Move this outside of 'body'
    private var formattedChangeLog: NSAttributedString {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.headIndent = 24.0
        paragraphStyle.firstLineHeadIndent = 0.0
        
        return NSAttributedString(
            string: String(localized: changeLog),
    //        string: changeLog,
            attributes: [.paragraphStyle: paragraphStyle]
        )
    }

 

    
    
    
    var body: some View {
        
//        let paragraphStyle = NSMutableParagraphStyle()
//        paragraphStyle.headIndent = 60.0         // Indents all wrapped lines by 60 points
//        paragraphStyle.firstLineHeadIndent = 0.0 // Keeps the first line starting at the left margin
//        
//        let attributedString = NSAttributedString(
//            string: changeLog,
//            attributes: [.paragraphStyle: paragraphStyle]
//        )
        
        
        NavigationStack { // Provides proper top/bottom spacing for Forms
            Form {
                
                Text("About")
                    .font(.system(size: 34, weight: .bold)) // Matches iOS Large Title size
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 10)
                    .listRowSeparator(.hidden)
                    .onAppear {
                        aboutInfo1 = applyTextStyles(to: aboutInfo)
                       // debugPrint("\(aboutInfo1)")
                    }
                
   
        .task {
            do {
                
                
                var isoDescription = "not found"
                if let range = viewModel.capturedOBDProtocol.range(of: ".protocol"),
                   range.upperBound < viewModel.capturedOBDProtocol.endIndex {
                    let rawCode = String(viewModel.capturedOBDProtocol[range.upperBound])
                    isoDescription = PROTOCOL(rawValue: rawCode)?.description ?? "not found"
                }
                
                  
                    var nhtsMake  = "not available"
                    var nhtsModel = "not available"
                    var nhtsModelYear = "not available"
                    var displayVIN = "****"
                    
                    if viewModel.getNHTSInfo {
                        displayVIN = viewModel.capturedVIN
                        let results = try await getVINInfo(vin: viewModel.capturedVIN)
                        if let firstInfo = results.Results.first {
                            vinInfo = firstInfo
                            nhtsMake = firstInfo.Make
                            nhtsModel = firstInfo.Model
                            nhtsModelYear = firstInfo.ModelYear}
                        }
                        
                    vehicleInfo = """
                        OBDII: \(viewModel.capturedAdapterName)
                        ELM27: \(viewModel.capturedELM327)
                        Type:  \(viewModel.capturedServiceType)
                        Protocol: \(isoDescription)
                        VIN: \(displayVIN)
                        Make: \(nhtsMake)
                        Model:  \(nhtsModel)
                        Year:  \(nhtsModelYear)
                        
                        """
                    
                } catch {
                    obdDebug("Failed to fetch VIN info: \(error)")
                }
            }
            
                
                ScrollView(.vertical, showsIndicators: true) {
                    
                    VStack(spacing: 8) {
                        // Custom Centered Large Title
                        //                        Text("About This App")
                        //                            .font(.system(size: 34, weight: .bold)) // Matches iOS Large Title size
                        //                            .frame(maxWidth: .infinity, alignment: .center)
                        //                            .padding(.top, 10)
                        //
                        // Your content goes here
                        
                        
                        
                        ForEach(1...9, id: \.self) { index in
                            if index == 1 {
                                Text(appInfo)
                                    .bold()
                                //  .frame(maxWidth: .infinity)
                                //    .multilineTextAlignment(.leading)
                                // .padding()
                                    .background(Color(.systemGray6))
                                //  .cornerRadius(8)}
                            }
                            if index == 2 {
                                Text("\(aboutInfo1)")
                                //   .font(.caption)
                                //.frame(maxWidth: .infinity)
                                //    .multilineTextAlignment(.leading)
                                //   .padding()
                                    .background(Color(.systemGray6))
                                //    .cornerRadius(8)}
                            }
                            if index == 3 {
                                Text("\(formattedChangeLog)")
                                .font(.caption)
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .multilineTextAlignment(.leading)
                                .padding()
                                .background(Color(.systemGray6))
                                //    .cornerRadius(8)}
                            }
                            if index == 4 {
                                Text("\(vehicleInfo)")
                                .font(.caption)
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .multilineTextAlignment(.leading)
                                .padding()
                                .background(Color(.systemGray6))
                                //    .cornerRadius(8)}
                            }
                            if index == 5 && viewModel.useUniqueID {
                               Text("\(vehicleID)")
                                .font(.caption)
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .multilineTextAlignment(.leading)
                                .padding()
                                .background(Color(.systemGray6))
                                //    .cornerRadius(8)}
                            }
                            if index == 6 {
                                Text(privacyPolicy)
                                .font(.caption)
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .multilineTextAlignment(.leading)
                                .padding()
                                .background(Color(.systemGray6))
                                //    .cornerRadius(8)}
                            }
                            
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        
                    }
                    //  .listRowSeparator(.hidden)
                    //  .padding(.horizontal)
                    // .frame(maxWidth: .infinity, alignment: .leading)
                }
                // Keep the bar empty so it doesn't collide with your custom title
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarBackButtonHidden(true)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: { dismiss() }) {
                            Image(systemName: "chevron.backward")
                            //Text("Close")
                        }
                    }
                }
                
                
                
            }
        }
    }
    
}

func applyTextStyles(to aboutInfo: AttributedString) -> AttributedString {
    var aboutInfo = aboutInfo
    var styleContainer = AttributeContainer()
    styleContainer.font = .system(.callout, weight: .regular)
    styleContainer.foregroundColor = .black

    if let range = aboutInfo.range(of: BuildDate) {
        aboutInfo[range].mergeAttributes(styleContainer)
        // Moved inside the if-let scope because 'range' only exists here
        // debugPrint("\(range)")
    }
    
    // Fixed capitalization and added missing parentheses
   // debugPrint("\(aboutInfo)")
    return aboutInfo
}


 // Helper Extension to clean up Bundle lookups
    extension Bundle {
       var appName: String { object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Unknown" }
       var appVersion: String { object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0" }
       var appBuild: String { object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0" }
            
       func infoValue(forKey key: String) -> String {
                return object(forInfoDictionaryKey: key) as? String ?? "N/A"
            }
        
        
        }

//
//####################################    Legal Info Page
//
struct LegalView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale)      private var currentLocale
    
    
    @State      private var isShowingInfo:    Bool = false
    
//    let kemoKonteh_SwiftOBD2_License: String = {
//        return """
    
    
var kemoKonteh_SwiftOBD2_License: LocalizedStringResource {
    var resource = LocalizedStringResource(
        "MIT_License_Swift",
    defaultValue: """
    
    MIT License
    
    SwiftOBD2 Library
    Copyright (c) 2024 Kemo Konteh
    
    """)
       resource.locale = currentLocale
       return resource   }
 
 var MIT_License: LocalizedStringResource {
     var resource = LocalizedStringResource(
         "MIT_License",
         defaultValue: """
         
    Permission is hereby granted, free of charge, to any person obtaining a copy \
    of this software and associated documentation files (the "Software"), to deal \
    in the Software without restriction, including without limitation the rights \
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell \
    copies of the Software, and to permit persons to whom the Software is \
    furnished to do so, subject to the following conditions:
    
    The above copyright notice and this permission notice shall be included in all \
    copies or substantial portions of the Software.
    
    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR \
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, \
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE \
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER \
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, \
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE \
    SOFTWARE.
    """)
      resource.locale = currentLocale
      return resource  }
    
    
    
    
//    let steveRichards_License: String = {
//    return """
//    MIT License
    
    var steveRichards_License: LocalizedStringResource {
        var resource = LocalizedStringResource(
            "MIT_License_Steve",
        defaultValue: """
        
    MIT License
        
    
    DRTE_Helper
    Copyright (c) 2026 Steve Richards
    
    """)
      resource.locale = currentLocale
      return resource  }
    


//    
//    let generalInfoTM: String = { // MB Sprinter TM disclaimer
//    return """
    var generalInfoTM: LocalizedStringResource {
        var resource = LocalizedStringResource(
            "generalInfoTM",
        defaultValue: """
            
    Trademark & Intellectual Property Disclaimer
    
    This application is independently \
    developed and is not affiliated with, authorized, maintained, sponsored, \
    or endorsed by Mercedes-Benz Group AG, Mercedes-Benz AG, Mercedes-Benz Vans, \
    or any of their affiliates or subsidiaries. 
    
    "MB", "Mercedes-Benz", "Mercedes.me",  \
    and "Sprinter" are registered trademarks(™) owned by Mercedes-Benz Group \
    AG (or its respective rights holders). Any use of these trademarked names, \
    model designations, or associated imagery within this application is \
    solely for the purpose of identifying and describing compatible \
    vehicle models, parts, or services under fair use principles. No claim \
    of ownership or official relationship is made to any Mercedes-Benz \
    intellectual property.
    """)
        resource.locale = currentLocale
        return resource  }
    
    var body: some View {
        NavigationStack { // Provides proper top/bottom spacing for Forms
            Form {
                
                Text("Legal Information")
                    .font(.system(size: 34, weight: .bold)) // Matches iOS Large Title size
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 10)
                    .listRowSeparator(.hidden)
                    
                
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 10) {
 
                        // Your content goes here
                        ForEach(1...10, id: \.self) { index in
                            if index == 7 {
                                Text("\(steveRichards_License)\n\(MIT_License)")
                                    .font(.caption)
                                    .frame(maxWidth: .infinity)
                                    .multilineTextAlignment(.leading)
                                    .padding()
                                    .background(Color(.systemGray6))
                                .cornerRadius(8)}
                            if index == 8 {
                                Text("\(kemoKonteh_SwiftOBD2_License)\n\(MIT_License)")
                                    .font(.caption)
                                    .frame(maxWidth: .infinity)
                                    .multilineTextAlignment(.leading)
                                    .padding()
                                    .background(Color(.systemGray6))
                                .cornerRadius(8)}
                            if index == 9 {
                                Text(generalInfoTM)
                                    .font(.caption)
                                    .frame(maxWidth: .infinity)
                                    .multilineTextAlignment(.leading)
                                    .padding()
                                    .background(Color(.systemGray6))
                                .cornerRadius(8)}
                        }
                    }
                    .padding(.horizontal)
                }
                // Keep the bar empty so it doesn't collide with your custom title
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarBackButtonHidden(true)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: { dismiss() }) {
                            Image(systemName: "chevron.backward")
                            //Text("Close")
                        }
                    }
                }
                

                
            }
        }
    }
}



//
//####################################    Preview and Execution
//
//#Preview("French") {
//    ContentView()
//        .environment(\.locale, Locale(identifier: "fr"))
//}
//#Preview {
//#Preview("English") {
//    @Previewable
//    @State var viewModel = ViewModel()
//    ContentView()
//        .environment(viewModel)
//        .environment(\.locale, Locale(identifier: "en"))
//}


