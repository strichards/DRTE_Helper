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


@MainActor
// MARK: - class ViewModel: ObservableObject
// @Observable
// class ViewModel  {
class ViewModel: ObservableObject {
    @Published var measurements:       [OBDCommand: MeasurementResult] = [:]
    @Published var connectionState:    ConnectionState = .disconnected
    @Published var fuelLevelResponse:  Result<DecodeResult, DecodeError> = .failure(.noData)
    @Published var speedResponse:      Result<DecodeResult, DecodeError> = .failure(.noData)
    //  @Published var vehicleSpeed:       Double = 0.0
    @Published var fuelRateResponse:   Result<DecodeResult, DecodeError> = .failure(.noData)   // Liters per hour
    @Published var isLoading = false
    @Published var isActive  = true
    @Published var isPolling = false
    //   @Published var approximate_MPG_Pub: Double = 0.0
    
    
    
    @AppStorage("fueltankSize")             var fueltankSize:           Double = 40.0
    @AppStorage("accumulatedFuelEconomy")   var accumulatedFuelEconomy: Double = 0.0
    @AppStorage("fuelEconomyCount")         var fuelEconomyCount:       Int = 0
    
    @AppStorage("useMetric")                var useMetric:    Bool   = false
    @AppStorage("fuelEconomy")              var fuelEconomy:  Double = 0.0
    
    @AppStorage("approximate_KPL_SF")       var approximate_KPL_SF:  Double = 0.0  //  kilometers per liter
    @AppStorage("approximate_MPG_SF")       var approximate_MPG_SF:  Double = 0.0
    @AppStorage("distanceToEmpty_SF")       var distanceToEmpty_SF:  Double = 0.0
    @AppStorage("gallonsRemaining_SF")      var gallonsRemaining_SF: Double = 0.0
    
    @AppStorage("accumulatedFuelEconomy_SF")  var accumulatedFuelEconomy_SF: Double = 0.0
    @AppStorage("fuelEconomyCount_SF")        var fuelEconomyCount_SF:       Int    = 0
    @AppStorage("fuelEconomy_SF")             var fuelEconomy_SF:            Double = 0.0
    
    @AppStorage("useUserFE")                  var useUserFE:          Bool   = false       // use user entered fuel Economy
    @AppStorage("userEnteredFE")              var userEnteredFE:      Double = 0.0         // user entered fuel Economy
    @AppStorage("autoResumeOBDII")            var autoResumeOBDII:    Bool   = false
    @AppStorage("useSimpleInterface")         var useSimpleInterface: Bool   = false       // Don't use OBD2 let user enter trip DTE
    
    
    
    var cancellables = Set<AnyCancellable>()
    public var obdService: OBDService?   //sr AI
    
    
    
    //#################################  Setup data variables outside of View
    
    //  Some conversion formulas
    //       Convert liters to gallons: \(\text{Gallons per Hour (GPH)} = \text{L/h} \div 3.7854\)
    //       Find GPH: Multiply your \(\text{L/h}\) rate by \(0.264172\) to convert it to Gallons per Hour (GPH).
    //       Find MPH: Ensure your speed is converted to Miles per Hour (\(\text{km/h} \times 0.621371\)).
    // These are instantaneous measurements and must be converted by # of samples / hour
    
    
    //   approximate Miles per Hour
    
    public var vehicleSpeed: Double {
        let speed1 = (try? speedResponse.get())  // speed seems to be KPH
        let speed = Double(speed1?.measurementResult?.value ?? 0.0)       //  vehicleSpeed =   // Adjusted minimum for Kilometers or Miles
        let speedInKPH = Measurement(value: speed, unit: UnitSpeed.kilometersPerHour)
        return useMetric ?  speedInKPH.value : speedInKPH.converted(to: .milesPerHour).value
    }
    
    
    //TODO: fix this code    approximate Liters per Kilometer
    public var approximateLPK: Double {
        let fuelRate = (try? fuelRateResponse.get())
        //   let speed = (try? speedResponse.get())
        let speed = vehicleSpeed
        return (fuelRate?.measurementResult?.value ?? 1.4) * speed
    }
    
    
    //   approximate Gallons per Hour
    public var approximateGPH: Double {
        let fuelRate = (try? fuelRateResponse.get())
        let calculatedGPH = (fuelRate?.measurementResult?.value ?? 0.0) * 0.264172  // convert liters to gallons
                                                                                    // Returns 0.0 if the calculation is exactly 0, otherwise caps the minimum at 0.25
        return calculatedGPH == 0.0 ? 0.0 : max(0.25, calculatedGPH)
    }
    
    
    
    //   approximate Liters  per Hour
    public var approximateLPH: Double {
        let fuelRate = (try? fuelRateResponse.get())
        let calculatedLPH = (fuelRate?.measurementResult?.value ?? 0.0)  // liters per Hour (native value returned by ECU)
                                                                         // Returns 0.0 if the calculation is exactly 0, otherwise caps the minimum at 0.25
        return calculatedLPH == 0.0 ? 0.0 : max(0.25, calculatedLPH)
    }
    
    
    
    public var approximateMPG: Double {
        //   let speed1 = (try? speedResponse.get())
        //   let speed = Double((speed1?.measurementResult?.value ?? 1.0))
        //   if !approximateGPH.isFinite || !speed.isFinite { return 0.0 }
        var calcApproximateMPG: Double = 0.0
        let gph = approximateGPH.isFinite ? approximateGPH : 0.0
        let speed = vehicleSpeed.isFinite ? vehicleSpeed : 0.0
        let sf = approximate_MPG_SF.isFinite ? approximate_MPG_SF : 0.0
        
        
   //     if speed == 0 && gph > 0 {
          if speed == 0  {
              calcApproximateMPG = 0.0 }
        else {
            if gph > 0 {
                calcApproximateMPG = speed / gph }
            else {
                calcApproximateMPG = 0.0 }
        }
        
        obdDebug("In approxMPG: SF:  \(sf)  speed: \(speed)  gph: \(gph)  calc_A_MPG: \(calcApproximateMPG)")
        
        //   if calcApproximateMPG.isFinite {
        //       if calcApproximateMPG < 1 {
        //           return sf }
        //      }
        //   return calcApproximateMPG.isFinite ? calcApproximateMPG : sf
        return calcApproximateMPG.isFinite ? calcApproximateMPG : 0
    }
    
    
    
    //TODO: fix this code to look like MPG approximate Kilometers per Liter
    public var approximateKPL: Double {
        var calcApproximateKPL: Double = 0.0
        let lph = approximateLPH.isFinite ? approximateLPH : 0
        let speed = vehicleSpeed.isFinite ? vehicleSpeed : 1
        let sf = approximate_KPL_SF.isFinite ? approximate_KPL_SF : 0.0
        if lph > 0 {
            calcApproximateKPL = speed /  lph }
        else {
            calcApproximateKPL = 3.86 }
        return calcApproximateKPL.isFinite ? calcApproximateKPL : sf
        
    }
    
    
    public var gallonsRemaining: Double {
        let fuelLevel = (try? fuelLevelResponse.get())
        let sf = gallonsRemaining_SF.isFinite ? gallonsRemaining_SF : 0.0
        //     obdDebug("In gallonsRemaining:  \(sf)")
        if (fuelLevel?.measurementResult?.value ?? 0.0) > 0 {
            let calcGallonsRemaining = (fuelLevel?.measurementResult?.value ?? 100.0) / 100   * fueltankSize
            return calcGallonsRemaining
        } else {
            return sf
        }
    }
    
    
    public var distanceToEmpty: Double {
        let mpg: Double
        if useUserFE  {
            mpg = userEnteredFE.isFinite  ?  userEnteredFE   : 2.4
           } else {
            if approximate_MPG_SF.isFinite {
                mpg = approximate_MPG_SF }
                 else {
                mpg = approximateMPG.isFinite  ?  approximateMPG   : 11 }
            }
         
        let gr =  gallonsRemaining.isFinite  ? gallonsRemaining  :  gallonsRemaining_SF
        let sf =  distanceToEmpty_SF.isFinite ? distanceToEmpty_SF : 0.0
        let calcDistanceToEmpty = gr * mpg
        obdDebug("In DTE: SF:  \(sf)  gr: \(gr)  mpg: \(mpg)  calcDTE: \(calcDistanceToEmpty) ")
        return calcDistanceToEmpty.isFinite ? calcDistanceToEmpty : sf
    }

    
    public var distanceToEmptySinceReset: Double {
        if !fuelEconomy.isFinite  { return gallonsRemaining * 10.0 }
        return gallonsRemaining *  fuelEconomy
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
  

        init(obdService: OBDService = OBDService(connectionType: .bluetooth)) {
            obdDebug(" === Trace === In ViewModel func  init.obdService ")
            self.obdService = obdService
            obdService.$connectionState
                .receive(on: DispatchQueue.main)
                .assign(to: \.connectionState, on: self)
                .store(in: &cancellables)
        }
        
    
    
   // MARK: - startContinousUpdates
    func startContinousUpdates() {
        obdDebug(" === Trace === In ViewModel func  startContinousUpdates ")
        obdService?.startContinuousUpdates([.mode1(.fuelLevel) ])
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
        obdService?.addPID(command)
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
        let obd2info = try await obdService?.startConnection(preferedProtocol: .protocol7)
        //  let obd2info = try await obdService.startConnection()
        print(obd2info!)
    }
    
    func stopConnection() {
        obdDebug(" === Trace === In ViewModel func  stopConnection")
        obdService?.stopConnection()
    }
    
    func switchConnectionType() {
        obdDebug(" === Trace === In ViewModel func  switchConnectionType")
        obdService?.switchConnectionType(.bluetooth)
    }
    
    func getStatus() async {
        obdDebug(" === Trace === In ViewModel func  getStatus")
        let status = try? await obdService?.getStatus()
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
        let troubleCodes = try? await obdService?.scanForTroubleCodes()
        print(troubleCodes ?? "nil")
    }
    
    
        // MARK: - fetchOBDDatafuelRate
    func fetchOBDDatafuelRate() async ->Result<DecodeResult, DecodeError>  {
        obdDebug(" === Trace === In ViewModel func  fetchOBDDatafuelRate")
        let fuelRateCommand = OBDCommand.mode1(.fuelRate)
        self.isLoading = true
        defer { self.isLoading = false  }         // Ensure isLoading resets when the function exits
        
        do {
         //   let response: Result<DecodeResult, DecodeError> = try await obdService?.sendCommand(fuelRateCommand)
            let response = try await obdService?.sendCommand(fuelRateCommand) ?? .failure(.invalidData)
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
         //   let response: Result<DecodeResult, DecodeError> = try await obdService?.sendCommand(fuelLevelCommand)
            let response = try await obdService?.sendCommand(fuelLevelCommand) ?? .failure(.invalidData)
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
          //  let response: Result<DecodeResult, DecodeError> = try await obdService?.sendCommand(speedCommand)
            let response = try await obdService?.sendCommand(speedCommand) ?? .failure(.invalidData)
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
     //   obdService?.disconnect()
        
        // 3. Clear delegate properties to break strong reference retain cycles
     //   obdService?.delegate = nil
        
        // 4. Nil out the instance so ARC can safely deallocate it from memory
        obdService = nil
    }
    
    
    
    
}
    
//
//####################################    Main Page
//

// MARK: - Content View
struct ContentView: View {
    
    @Environment(\.dismiss)                 private var dismiss
    @Environment(\.restartApp)                      var restartApp
    
    @EnvironmentObject                              var viewModel:   ViewModel
    @StateObject                            private var obdService = OBDService()

    
    @AppStorage("fueltankSize")             private var fueltankSize: Double = 0.0
    @AppStorage("fueltankSizeOEM")          private var fueltankSizeOEM: Double = 0.0
    @AppStorage("accumulatedFuelEconomy")   private var accumulatedFuelEconomy: Double = 0.0
    @AppStorage("fuelEconomyCount")         private var fuelEconomyCount: Int = 0
    @AppStorage("pollingInterval")          private var pollingInterval: Int = 0
    @AppStorage("autoResumeOBDII")                  var autoResumeOBDII: Bool   = false
    @AppStorage("useSimpleInterface")       private var useSimpleInterface: Bool   = false       // Don't use OBD2 let user enter trip DTE

    
    @State          var latestConnectionState: ConnectionState = .disconnected
    @State  private var StopbuttonText  = "Stop Polling"
    @State  private var StartbuttonText = "Restart Polling"
    @State          var pollerTask: Task<Void, Never>? = nil
    
    @State      private var isShowingSettings = false
    @State      private var showMenu = false
    @FocusState private var isFieldFocused:    Bool
    @State      private var currentDTE: Double = 0.0
    @State      private var inputString:     String = ""
//    @Binding            var isPolling:  Bool
    
    
    
    //#################################  View to Display data
    // MARK: - some View
    var body: some View {
        
        
        NavigationStack {
            
           
                     
            if useSimpleInterface {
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
                                var calculatedDTE: Double { return ( (currentDTE * fueltankSize ) / fueltankSizeOEM )}
                                Text("\(calculatedDTE,  specifier: "%3.2f")  ")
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
                                SetFromUserRestore(autoResumeOBDII)
                                pollerTask?.cancel()
                                viewModel.stopPolling()
                                viewModel.stopConnection()
                                obdService.resetComms()
                                viewModel.clearAllMemoryAndInstance()
                                restartApp()
                            }) {
                                Label("Restart App", systemImage: "arrow.clockwise")
                            }
                        } label: {
                            Image(systemName: "line.3.horizontal")
                        }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
        
            } else {
                Form {
                    
                    VStack(spacing: 5) {
                        //    Spacer()
                        let  latestConnectionState = viewModel.connectionState
                        
                        if viewModel.connectionState == .connectedToVehicle {
                            Text("Connection State:  \(String(describing: latestConnectionState)) ")
                                .bold()
                        }  else {
                            if viewModel.connectionState == .connectedToAdapter {
                                Text("Connection State:  \(String(describing: latestConnectionState)) ")
                                    .bold()
                            } else {
                                Text("Connection State: \(String(describing: latestConnectionState)) ")
                                    .bold()
                            }
                        }
                        Spacer()
                        
                        //     let fuelUsage = (try?  viewModel.fuelRateResponse.get())
                        // Engine Fuel Rate Section
                        //   if (fuelUsage?.measurementResult?.value ?? 0.0 ) > 0 {
                        if viewModel.connectionState == .connectedToVehicle {
                            let fuelRate = (try?  viewModel.fuelRateResponse.get()  )
                            Text("Fuel Rate Usage LPH: \(fuelRate?.measurementResult?.value ?? 0.0, specifier: "%2.2f") GPH: \(viewModel.approximateGPH,  specifier: "%2.2f") ")
                            //   Text("            Engine Fuel Rate: \(viewModel.fuelRateResponse ?? 0.0,  specifier: "%2.2f")  L/H ")
                            //   Text("            Engine Fuel Rate: (missing)  L/H ")
                        } else {
                            Text("Engine Fuel Rate:  N/A  ")
                        }
                        
                        
                        
                        
                        
                        // Fuel Tank Level Section
                        if viewModel.connectionState == .connectedToVehicle {
                            //   if (fuelUsage?.measurementResult?.value ?? 0.0 ) > 0 {
                            // Example assuming you can extract a Double from the success case
                            let fuelLevel = (try? viewModel.fuelLevelResponse.get())
                            Text("Fuel Tank Level: \(fuelLevel?.measurementResult?.value ?? 0.0, specifier: "%3.2f") %")
                            //  Text("            Fuel Tank Level: \(viewModel.fuelLevelResponse,  specifier: "%2.2f") % ")
                        } else {
                            Text("Fuel Tank Level:  N/A  ")
                        }
                        
                        
                        
                        
                        // Vehicle Speed Section
                        if viewModel.connectionState == .connectedToVehicle {
                            if viewModel.useMetric {
                                Text("Vehicle Speed KPH: \(viewModel.vehicleSpeed, specifier: "%3.2f") ")
                            } else {
                                Text("Vehicle Speed MPH: \(viewModel.vehicleSpeed, specifier: "%3.2f") ")
                            }
                        } else {
                            Text("Vehicle Speed: N/A  ")
                        }
                        
                        
                        // Extracted computed math results displayed safely
                        HStack {
                            Text("Gallons Remaining:  ")
                            Text("\(viewModel.gallonsRemaining, specifier: "%2.2f") ")  // FTS: \(fueltankSize, specifier: "%3.2f")")
                                .onChange(of: viewModel.gallonsRemaining) { _, newValue in
                                    if newValue  > 0 {
                                        viewModel.gallonsRemaining_SF = viewModel.gallonsRemaining }    }
                        }
                        
                        
                        
                        Text("Distance to Empty: \(viewModel.distanceToEmpty,  specifier: "%3.2f")  ")
                            .foregroundStyle(!viewModel.useUserFE ? .black : .blue)
                            .onChange(of: viewModel.distanceToEmpty) { _, newValue in
                                if newValue  > 0 {
                                    viewModel.distanceToEmpty_SF = viewModel.distanceToEmpty  } }
                        //   Text("Last Known DTE: \(distanceToEmpty_SF,   specifier: "%3.2f")  ")
                        
                        if viewModel.useUserFE {
                            Text("Miles per Gallon From Settings:  \(viewModel.userEnteredFE,   specifier: "%3.2f")  ")
                                .foregroundStyle(!viewModel.useUserFE ? .black : .blue)
                            //  .onChange(of: viewModel.userEnteredFE ) { _, newValue in
                            //      if newValue  > 0 {
                            //          viewModel.approximate_MPG_SF = viewModel.fuelEconomy_SF }    }
                            //   Text("Last Known MPG: \(approximate_MPG_SF,   specifier: "%3.2f")  ")
                        }  else  {
                            Text("Miles per Gallon Since Fill:  \(viewModel.fuelEconomy_SF,   specifier: "%3.2f")  ")
                                .onChange(of: viewModel.fuelEconomy_SF ) { _, newValue in
                                    if newValue  > 0 {
                                        viewModel.approximate_MPG_SF = viewModel.fuelEconomy_SF }    }
                            //   Text("Last Known MPG: \(approximate_MPG_SF,   specifier: "%3.2f")  ")
                        }
                        
                        
                        Text("MPG Since Last Reset: \(viewModel.fuelEconomy,   specifier: "%3.2f")  ")
                        
                        
                        
                        
                        
                        Section() {
                            Spacer()
                            Spacer()
                            VStack(spacing: 25) {
                                Text("DTE since reset: ")
                                    .multilineTextAlignment(.trailing)
                                    .textFieldStyle(.roundedBorder)
                                    .bold()
                                    .cornerRadius(10)
                                    .foregroundStyle(.black)
                                    .font(.largeTitle)
                                Text("\(viewModel.distanceToEmptySinceReset,  specifier: "%3.2f")  ")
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
                    
                    VStack(spacing: 5) {
                        Button("Connect OBD-II") {
                            Task {
                                do {
                                    pollerTask?.cancel()
                                    viewModel.stopPolling()
                                    viewModel.stopConnection()
                                    try await viewModel.startConnection()
                                    // Pass the view model reference directly to the actor
                                    // let poller = DataPoller(viewModel: viewModel)
                                    
                                    pollerTask = Task {
                                        viewModel.isPolling =  true
                                        viewModel.isActive = true
                                        await poller.startPolling(interval: UInt64(pollingInterval), isPolling: viewModel.isPolling)
                                    }
                                } catch {
                                    print("Connection error: \(error)")
                                }
                            }
                        }
                        .buttonStyle(.bordered)
                        .bold()
                        .foregroundColor(.black)
                        
                        Button("Disconnect OBD-II") {
                            pollerTask?.cancel()
                            viewModel.stopPolling()
                            viewModel.stopConnection()
                            
                        }
                        
                        
                        .buttonStyle(.bordered)
                        .font(.headline)
                        .bold()
                        .foregroundColor(.black)
                        
                        Button(action: {
                            if viewModel.isActive {
                                pollerTask?.cancel()
                                viewModel.stopPolling()
                               // viewModel.stopContinuousUpdates()
                                viewModel.isActive = false
                                viewModel.isPolling = false
                            } else {
                                viewModel.isActive = true
                                pollerTask = Task {
                                    viewModel.isPolling = true
                                    await poller.startPolling(interval: UInt64(pollingInterval), isPolling: viewModel.isPolling)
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
                
                
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Menu {
                            NavigationLink(destination: SettingsView() ) {
                                Label("Settings", systemImage: "gearshape")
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
                                SetFromUserRestore(autoResumeOBDII)
                                pollerTask?.cancel()
                                viewModel.stopPolling()
                                viewModel.stopConnection()
                                obdService.resetComms()
                                viewModel.clearAllMemoryAndInstance()
                                restartApp()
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
       

      currentDTE = typedValue
       
      formatDoubleToStringCurrentDTE(currentDTE)
      isFieldFocused = false
   }
   
   private func formatDoubleToStringCurrentDTE(_ value: Double) {
       if value.truncatingRemainder(dividingBy: 1) == 0 {
           inputString = String(format: "%.1f", value)
       } else {
           inputString = String(format: "%.1f", value)
       }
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
            if await viewModel.connectionState != .connectedToVehicle {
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
                    
                case .failure(let error):
              //      let fuelRate = 0.0
                    obdDebug("Error decoding OBD data fuelRate: \(error)")
                    
            }
             
            let speed1: Result<DecodeResult, DecodeError> =  await viewModel.fetchOBDDataSpeed()
            switch speed1 {
                        //                      case .success(let speed):
                case .success(let speed):
                    obdDebug("In polling speed:  \(speed)")
                    obdDebug("In polling speed:  \(speed1)")
                    
                case .failure(let error):
       //             let speed = 0.0
                    obdDebug("Error decoding OBD data speed: \(error)")
                    
            }
            
            
                //   Normalized fuelEconomy in MPG (later convert to LitersPerKilometer by dividing the fuel economy value by 2.352)
                // skip excessive MPG as they seem to excessively skew results
            var normalizedFuelEconomy: Double {
                if viewModel.approximateMPG.isFinite && viewModel.approximateMPG > 0 && viewModel.approximateMPG < 60 {
                    viewModel.fuelEconomyCount += 1
                    viewModel.accumulatedFuelEconomy += viewModel.approximateMPG}
                obdDebug("Normalizing Fuel Economy: \(viewModel.approximateMPG) -  count: \(viewModel.fuelEconomyCount)  Accum: \(viewModel.accumulatedFuelEconomy)")
                guard viewModel.fuelEconomyCount > 0 else {
                    return 0.0
                }
                return Double (viewModel.accumulatedFuelEconomy / Double (viewModel.fuelEconomyCount))
            }
            
            // skip excessive MPG as they seem to excessively skew results
            var normalizedFuelEconomy_SF: Double {
                if viewModel.approximateMPG.isFinite && viewModel.approximateMPG > 0 && viewModel.approximateMPG < 60 {
                      viewModel.fuelEconomyCount_SF += 1
                      viewModel.accumulatedFuelEconomy_SF += viewModel.approximateMPG}
                obdDebug("Normalizing Fuel Economy SF: aMPG: \(viewModel.approximateMPG) -  count: \(viewModel.fuelEconomyCount_SF)  Accum: \(viewModel.accumulatedFuelEconomy_SF)")
                guard viewModel.fuelEconomyCount_SF > 0 else {
                    return 0.0
                }
                return Double (viewModel.accumulatedFuelEconomy_SF / Double (viewModel.fuelEconomyCount_SF))
            }
            
            
            
        //           let speed = await viewModel.fetchOBDDataSpeed()
        //            let fuelLevel = await viewModel.fetchOBDDatafuelLevel()
            
        // Thread-safe update back to Main actor view model
    //TODO: fix when not real fuel level returned it clears counters (this appears to be fixed needs more testing)
            await MainActor.run {
                viewModel.fuelEconomy = normalizedFuelEconomy
                viewModel.fuelEconomy_SF = normalizedFuelEconomy_SF
                viewModel.fuelRateResponse =  fuelRate1
                viewModel.speedResponse = speed1
                viewModel.fuelLevelResponse = fuelLevel1
                
                let fuelLevelx = (try? viewModel.fuelLevelResponse.get())
                let calcGallonsRemaining = (fuelLevelx?.measurementResult?.value ?? 0.0) / 100 * viewModel.fueltankSize
                obdDebug("FuelLevelCalc: \(calcGallonsRemaining) -  Stored fuelLevel: \(viewModel.gallonsRemaining_SF)")
                
                
                if  (calcGallonsRemaining - 0.5) >  viewModel.gallonsRemaining_SF {
                    viewModel.accumulatedFuelEconomy_SF = 0.0
                    viewModel.fuelEconomyCount_SF = 0
                    viewModel.fuelEconomy_SF = 0.0
                    viewModel.gallonsRemaining_SF = 0.0
                    viewModel.distanceToEmpty_SF = 0.0
                    viewModel.approximate_MPG_SF = 0.0
                    viewModel.approximate_KPL_SF = 0.0
                                        
                }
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
        @Environment(\.dismiss) private var dismiss
     @EnvironmentObject                              var viewModel:  ViewModel
        
    // AppStorage bindings
        @AppStorage("pollingInterval")          private var pollingInterval: Int = 0
        
        @AppStorage("fueltankSizeOEM")          private var fueltankSizeOEM: Double  = 0.0
        @AppStorage("fueltankSize")             private var fueltankSize:    Double  = 0.0
        @AppStorage("accumulatedFuelEconomy")   private var accumulatedFuelEconomy: Double = 0.0
        @AppStorage("fuelEconomyCount")         private var fuelEconomyCount = 0
        
        @AppStorage("useMetric")                private var useMetric       = false
        @AppStorage("autoResumeOBDII")          private var autoResumeOBDII = false
        @AppStorage("useUserFE")                private var useUserFE       = false       // use user entered fuel Economy
        @AppStorage("userEnteredFE")            private var userEnteredFE   = 0.0         // user entered fuel Economy
     
        @AppStorage("approximate_KPL_SF")               var approximate_KPL_SF: Double = 0.0
        @AppStorage("approximate_MPG_SF")               var approximate_MPG_SF: Double = 0.0
        @AppStorage("distanceToEmpty_SF")               var distanceToEmpty_SF:  Double = 0.0
        @AppStorage("gallonsRemaining_SF")              var gallonsRemaining_SF:  Double = 0.0
        
        @AppStorage("accumulatedFuelEconomy_SF")        var accumulatedFuelEconomy_SF: Double = 0.0
        @AppStorage("fuelEconomyCount_SF")              var fuelEconomyCount_SF: Int = 0
        @AppStorage("fuelEconomy_SF")                   var fuelEconomy_SF:  Double = 0.0
        @AppStorage("useSimpleInterface")       private var useSimpleInterface: Bool   = false       // Don't use OBD2 let user enter trip DTE
        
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
        
        
  
        
//                NavigationStack {
//                    Text("Main Content")
//                        .navigationTitle("Home")
//                        .toolbar {
//                            ToolbarItem(placement: .topBarLeading) {
//                                Button {
//                                    isMenuOpen.toggle()
//                                } label: {
//                                    Image(systemName: "line.3.horizontal")
//                                }
//                            }
//                        }
//                }
//            
        
        
        
     
        
            // Clamping Boundaries
        private var fuelminLevel: Double {
            useMetric ? 37.85 : 10.0 // Adjusted minimum for Liters vs Gallons
        }
        
        private var fuelmaxLevel: Double {
            useMetric ? 189.27 : 50.0
        }
        
         let helpSimpleInterface = """
             Don't use OBD2 to calculate distance remaining, use simple math  \
             to generate based on new tank size. 
             """
         let helpUnits = """
            Units type selection for display or calculation: (off) for "US MPG"  \
            (on) for "L/110K" or "Imperial MPG" for British. 
            """
         let helpPoll = """
             Polling interval betwen requests to OBDII adapter, in  \
             general 1 second is good.  
             """
         let helpOEMTank = """
             OEM Fuel Tank size in gallons or liters depending on \
             metric units switch. You can lookup size using a VIN decoder \
             like this one\n\nwww.edmunds.com/how-to/how-to-quickly-decode-your-vin.html\n\n\
             though this is not an endorsement of this service.
             """
         let helpTank = """
             New Fuel Tank size in gallons or liters depending on \
             metric units switch.  
             """
         let helpClearEconomy = """
             Clear long term fuel economy counters. This clears the \
             counters used to calculate Large DTE display.  
             You must STOP polling (Stop Continuous Update) from main screen before clearing
             """
         let helpShowEconomy = """
             AFE = Accumulated Fuel Economy   Count is number of times \
             sample taken. AFE \u{00F7} count to get avg. fuel economy.  
             """
         let helpClearRefill = """
             Clear accumulaters since last tank refill. These clear \
             automatically if tank fuel fill percentage increases.
             You must STOP polling (Stop Continuous Update) from main screen before clearing
             """
         let helpShowRefill = """
             AFE: Accumulated Fuel Economy   Count: Number of times \
             sample taken. FE: Fuel Economy Remain: Fuel remaining \
             DTE: Distance to empty MPG: Miles per gallon  LPK: Liters \
             per 100 kilometers
             """
         let helpResume = """
             Autoresume session should automatically reconnect OBDII \
             adapter. It is not currently working and may be implemented \
             in a future release. 
             """
         let helpOverrideFE = """
             Use entered average fuel economy to calculate \
             DTE. When enable fields using this will be hilighted in blue.
             """
         let helpOverrideValue = """
             Enter average fuel economy value from your trip odometer \
             used to manually calculate DTE rather than using OBDII counters.
             """
    
        
        var body: some View {
            
          
            
            
            
            NavigationStack { // Provides proper top/bottom spacing for Forms
                Form {
                    
                    Section(header: Text("Units & Performance")) {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle("Use Metric Units (Liters)", isOn: $useMetric)
                                .toggleStyle(.switch)
                                .touchHelp("\(helpUnits)")
                            
                            
                            Picker("Polling Interval", selection: $pollingInterval) {
                                ForEach([1, 5, 7, 11, 15, 25, 60], id: \.self) { number in
                                    Text("\(number)s").tag(number)
                                }
                            }
                            .pickerStyle(.menu)
                            .touchHelp("\(helpPoll)")
                            
                            Toggle("Simple Interface (No OBDII)", isOn: $useSimpleInterface)
                                .toggleStyle(.switch)
                                .touchHelp("\(helpSimpleInterface)")
                            
                            
                            //    Toggle("Try to automatically resume OBDII session", isOn: $autoResumeOBDII)
                            Toggle("Try to automatically resume OBDII session", isOn:  $dummy )
                                .tint(autoResumeOBDII  ? .green : .gray)
                                .touchHelp("\(helpResume)")
                            
                            Text("Experimental - unimplemented - results unpredictable")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .onChange(of: dummy) { _, isDummy in
                                    dummy = false
                                }
                          }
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
                                    .touchHelp("\(helpOEMTank)")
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
                                    .touchHelp("\(helpTank)")
                                    .onChange(of: isFieldFocused) { _, isFocused in
                                        if !isFocused {
                                            commitAndClampValue()
                                        }
                                    }
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Toggle("Override calculated Fuel Economy", isOn: $useUserFE)
                                    .foregroundStyle(!useUserFE ? .black : .blue)
                                    .tint(useUserFE  ? .green : .gray)
                                    .touchHelp("\(helpOverrideFE)")
                                HStack {
                                    Text("Fuel Economy Value:")
                                        .foregroundStyle(!useUserFE ? .black : .blue)
                                    TextField("usage per distance", text: $inputStringFE)
                                        .buttonStyle(.plain)
                                        .keyboardType(.decimalPad)
                                        .focused($isFieldFocusedFE)
                                        .multilineTextAlignment(.trailing)
                                        .textFieldStyle(.roundedBorder)
                                        .touchHelp("\(helpOverrideValue)")
                                        .onChange(of: isFieldFocusedFE) { _, isFocusedFE in
                                            if !isFocusedFE  {
                                                commitAndClampValueFE()
                                            }
                                          }
                                        }
                                  //  Text("FEV: \(userEnteredFE, specifier: "%.2f") ")
                                  //    .foregroundStyle(!useUserFE ? .black : .blue)
                                  //    .font(.caption)
                                  //    .foregroundStyle(.secondary)
                              }
                            
                            
                        }
                        

                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle("Clear Fuel Economy Counters", isOn: $clearFECounters)
                            .tint(clearSFCounters  ? .green : .gray)
                            .toggleStyle(.switch)
                            .disabled(viewModel.isPolling)
                            .touchHelp("\(helpClearEconomy)")
                        
                        Text("AFE: \(accumulatedFuelEconomy, specifier: "%.2f") | Count: \(fuelEconomyCount) | Polling: \(viewModel.isPolling)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .touchHelp("\(helpShowEconomy)")
                            .onChange(of: clearFECounters) { _, isToClear in
                                if isToClear {
                                    viewModel.accumulatedFuelEconomy = 0.0
                                    viewModel.fuelEconomyCount = 0
                                    clearFECounters = false
                                }
                            }
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle("Clear Accumulators Since Tank Fill", isOn: $clearSFCounters)
                            .tint(clearSFCounters  ? .green : .gray)
                            .toggleStyle(.switch)
                            .disabled(viewModel.isPolling)
                            .touchHelp("\(helpClearRefill)")
                            Text("AFE: \(accumulatedFuelEconomy_SF, specifier: "%.2f") | Count: \(fuelEconomyCount_SF)")
                              .font(.caption)
                              .foregroundStyle(.secondary)
                              .touchHelp("\(helpShowRefill)")
                            Text("FE: \(fuelEconomy_SF, specifier: "%.2f") | Remain: \(gallonsRemaining_SF)")
                              .font(.caption)
                              .foregroundStyle(.secondary)
                            Text("DTE: \(distanceToEmpty_SF, specifier: "%.2f") | ~MPG: \(approximate_MPG_SF)  | ~KPL: \(approximate_KPL_SF)")
                              .font(.caption)
                              .foregroundStyle(.secondary)
                            .onChange(of: clearSFCounters) { _, isToClear in
                                if isToClear  {
                                    obdDebug("In Clear Accumulators: fesf: \(fuelEconomyCount_SF)  dtesf: \(distanceToEmpty_SF)   ")
                                    viewModel.accumulatedFuelEconomy_SF = 0.0
                                    viewModel.fuelEconomyCount_SF = 0
                                    viewModel.fuelEconomy_SF = 0.0
                                    viewModel.gallonsRemaining_SF = 0.0
                                    viewModel.distanceToEmpty_SF = 0.0
                                    viewModel.approximate_MPG_SF = 0.0
                                    viewModel.approximate_KPL_SF = 0.0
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
            }
    
#if DEBUG
            .onAppear {
                print(UserDefaults.standard.dictionaryRepresentation())
                print(URL.libraryDirectory.appending(path: "Preferences").path())
            }
            
#endif
            
            .onAppear {
                formatDoubleToString(fueltankSize)
                formatDoubleToStringOEM(fueltankSizeOEM)
                formatDoubleToStringFE(userEnteredFE)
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
                formatDoubleToString(fueltankSize)
                return
            }
            
                // Clamp between metric/imperial limits
            if typedValue > fuelmaxLevel {
                fueltankSize = fuelmaxLevel
            } else if typedValue < fuelminLevel {
                fueltankSize = fuelminLevel
            } else {
                fueltankSize = typedValue
            }
            
            formatDoubleToString(fueltankSize)
            isFieldFocused = false
        }
     
     
         private func formatDoubleToString(_ value: Double) {
             if value.truncatingRemainder(dividingBy: 1) == 0 {
                 inputString = String(format: "%.1f", value)
             } else {
                 inputString = String(format: "%.1f", value)
             }
         }
     
     
     private func commitAndClampValueOEM() {
             // Handle localized decimal separators safely
         let sanitized = inputStringOEM.replacingOccurrences(of: ",", with: ".")
         
         guard let typedValue = Double(sanitized) else {
             formatDoubleToStringOEM(fueltankSizeOEM)
             return
         }
         
             // Clamp between metric/imperial limits
         if typedValue > fuelmaxLevel {
             fueltankSizeOEM = fuelmaxLevel
         } else if typedValue < fuelminLevel {
             fueltankSizeOEM = fuelminLevel
         } else {
             fueltankSizeOEM = typedValue
         }
         
         formatDoubleToStringOEM(fueltankSizeOEM)
         isFieldFocusedOEM = false
     }

     

     
     private func formatDoubleToStringOEM(_ value: Double) {
         if value.truncatingRemainder(dividingBy: 1) == 0 {
             inputStringOEM = String(format: "%.1f", value)
         } else {
             inputStringOEM = String(format: "%.1f", value)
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
             formatDoubleToStringFE(userEnteredFE)
             return
         }
         
             // Clamp between metric/imperial limits
 //        if typedValue > fuelmaxLevel {
 //            fueltankSize = fuelmaxLevel
 //        } else if typedValue < fuelminLevel {
 //            fueltankSize = fuelminLevel
 //        } else {
        userEnteredFE = typedValueFE
 //        }
         
        formatDoubleToStringFE(userEnteredFE)
        isFieldFocusedFE = false
     }
     
     private func formatDoubleToStringFE(_ value: Double) {
         if value.truncatingRemainder(dividingBy: 1) == 0 {
             inputStringFE = String(format: "%.1f", value)
         } else {
             inputStringFE = String(format: "%.1f", value)
         }
     }
  //=============User entered fuel economy functions
  //====================================================== end
     
    }


//
//####################################    Info Page
//
struct InfoView: View {
    @Environment(\.dismiss) private var dismiss
    
    @State      private var isShowingInfo:    Bool = false
    


    let generalInfoI: String = {
    return """
    The DRTE_Helper ("Distance Remaining To Empty") App is used to calculate the \
    "Distance To Empty" on MB Sprinter™ vans with \
    non OEM fuel tank. The calculations rely \
    on OBDII readings "Fuel Level", "Vehicle Speed",\ 
     and "Engine Fuel Usage Rate." The \
    DRTE is calculated by using the speed and fuel \
    usage rate to calculate an average "MPG/LP100K" "Fuel Economy Rate." \ 
    The percentage of fuel remaining in the tank is multiplied by \
    the fuel tank size to get the volume of fuel \
    remaining in the tank. The available volume units are \
    multiplied by the average fuel economy rate to get the DRTE. \
    The fuel tank size is a constant and the "Fuel Level" \ 
    is accurate any time there is a OBDII App connection. The \
    average more accurate fuel economy reading  depends upon the App being actively \
    connected during driving. To get a "Point in Time" \
    estimate you should enter the average fuel economy rate (MPG/LP100K) returned on the \
    trip vehicle odometer and enable the setting for manual MPG/LP100K.\n\n\
    Pull down keyboard to dismiss and cause data entry field to be recorded.\n\n\
    Long press info circles to keep open, short press to auto dismiss.\n
    """
    }()
    
    let generalInfoM: String = { //Metric info
    return """
    """
    }()
    
    let generalInfoOBD2: String = { //Metric info
    return """
    These OBD2 adapters have been tested and shown to work. \
    This is not an endorsement of any particuler OBD2 adapter.\n\
    
    vLinker MC+  BLE+Bluetooth\n\
    VEEPeak OBD-II Scan Tool\n\
    
    These adapters are not currently working.\n\
    DA 100 \
    
    """
    }()
    
    
    
    
    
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
                                Text("\(generalInfoI)")
                                    .font(.caption)
                                    .frame(maxWidth: .infinity)
                                    .multilineTextAlignment(.leading)
                                    .padding()
                                    .background(Color(.systemGray6))
                                .cornerRadius(8)}
                            if index == 3 {
                                Text("\(generalInfoOBD2)")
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
    @Environment(\.dismiss) private var dismiss
    
    @State      private var isShowingInfo:    Bool = false
    @State              var aboutInfo1:       AttributedString = ""
    
    let changeLog: String = {
        return """
     Public Link to Join via TestFlight:
     https://testflight.apple.com/join/Csx3uT1y
     
     Change Log:
            Initial Release \n
     Build 5:
            Made default polling interval 1 second from 5.\n
     Build 6:
            Modify Fuel Economy calculations to more closely reflect vechicle caclulations\n
     Build 7:
            Rework clear accumulators
            Modify Polling to not corrupt connections status
            Modify fuel economy algorithms to be somewhat more accurate
            Change default polling interval back to 5 seconds
            Lock out clear accumulator toggles when app actively polling
     
     
     
     """   }()
    
    
    
    let appInfo = "App Information:"
    
    //    var aboutInfo: String = { //Metric info
    //   return """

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
    
    
    
    
    
    
    
    
    var body: some View {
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
                
                
                ScrollView(.vertical, showsIndicators: true) {
                    
                    VStack(spacing: 0) {
                        // Custom Centered Large Title
                        //                        Text("About This App")
                        //                            .font(.system(size: 34, weight: .bold)) // Matches iOS Large Title size
                        //                            .frame(maxWidth: .infinity, alignment: .center)
                        //                            .padding(.top, 10)
                        //
                        // Your content goes here
                        ForEach(1...9, id: \.self) { index in
                            if index == 1 {
                                Text("\(appInfo)")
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
                                Text("\(changeLog)")
                                //   .font(.caption)
                                //.frame(maxWidth: .infinity)
                                //    .multilineTextAlignment(.leading)
                                //   .padding()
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
    
    @State      private var isShowingInfo:    Bool = false
    
    let kemoKonteh_SwiftOBD2_License: String = {
        return """
    MIT License
    
    SwiftOBD2 Library
    Copyright (c) 2024 Kemo Konteh
    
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
    """
    }()
    
    let steveRichards_License: String = {
    return """
    MIT License
    
    DRTE_Helper
    Copyright (c) 2026 Steve Richards
    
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
    """
    }()

    
    let generalInfoTM: String = { // MB Sprinter TM disclaimer
    return """
    Trademark & Intellectual Property Disclaimer
    
    This application is independently \
    developed and is not affiliated with, authorized, maintained, sponsored, \
    or endorsed by Mercedes-Benz Group AG, Mercedes-Benz AG, Mercedes-Benz Vans, \
    or any of their affiliates or subsidiaries. 
    
    "MB", "Mercedes-Benz", \
    and "Sprinter" are registered trademarks owned by Mercedes-Benz Group \
    AG (or its respective rights holders). Any use of these trademarked names, \
    model designations, or associated imagery within this application is \
    solely for the purpose of identifying and describing compatible \
    vehicle models, parts, or services under fair use principles. No claim \
    of ownership or official relationship is made to any Mercedes-Benz \
    intellectual property.
    """
    }()
    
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
// Custom Centered Large Title
//                        Text("About This App")
//                            .font(.system(size: 34, weight: .bold)) // Matches iOS Large Title size
//                            .frame(maxWidth: .infinity, alignment: .center)
//                            .padding(.top, 10)
//
                        // Your content goes here
                        ForEach(1...9, id: \.self) { index in
                            if index == 7 {
                                Text("\(steveRichards_License)")
                                    .font(.caption)
                                    .frame(maxWidth: .infinity)
                                    .multilineTextAlignment(.leading)
                                    .padding()
                                    .background(Color(.systemGray6))
                                .cornerRadius(8)}
                            if index == 8 {
                                Text("\(kemoKonteh_SwiftOBD2_License)")
                                    .font(.caption)
                                    .frame(maxWidth: .infinity)
                                    .multilineTextAlignment(.leading)
                                    .padding()
                                    .background(Color(.systemGray6))
                                .cornerRadius(8)}
                            if index == 9 {
                                Text("\(generalInfoTM)")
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

#Preview {
//@Previewable
    ContentView()
 //       .environment(settings)
    
}


// Usage:
//let poller = DataPoller()
//let pollingTask = Task {
//    await poller.startPolling(interval: 5) // Poll every 5 seconds
//}

// To stop polling later:
// Task { await poller.stopPolling() }
// or pollingTask.cancel()
//@Observable
//class AppSettings {
//    var useMetric: Bool = false
//}

//#Preview {
//    @Previewable
//    @State var settings = AppSettings()
//
//    ContentView()
//        .environment(settings)
//}
