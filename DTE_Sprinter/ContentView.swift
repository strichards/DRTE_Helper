//
//  ContentView.swift
//  DTE_Sprinter
//
//  Created by Steve on 7/27/26 from sample code
//




import SwiftUI
import SwiftOBD2
import Combine


@MainActor
// MARK: - class ViewModel: ObservableObject
class ViewModel: ObservableObject {
    @Published var measurements:       [OBDCommand: MeasurementResult] = [:]
    @Published var connectionState:    ConnectionState = .disconnected
    @Published var fuelLevelResponse:  Result<DecodeResult, DecodeError> = .failure(.noData)
    @Published var speedResponse:      Result<DecodeResult, DecodeError> = .failure(.noData)
  //  @Published var vehicleSpeed:       Double = 0.0
    @Published var fuelRateResponse:   Result<DecodeResult, DecodeError> = .failure(.noData)   // Liters per hour
    @Published var isLoading = false
    @Published var isPolling = false
    @Published var isActive  = true
 //   @Published var approximate_MPG_Pub: Double = 0.0
    
    @AppStorage("fueltankSize")             var fueltankSize: Double = 0.0
    
    @AppStorage("fuelEconomy")              var fuelEconomy:  Double = 0.0
    @AppStorage("accumulatedFuelEconomy")   var accumulatedFuelEconomy: Double = 0.0
    @AppStorage("fuelEconomyCount")         var fuelEconomyCount: Int = 0
    @AppStorage("useMetric")                var useMetric: Bool = false
    
    @AppStorage("approximate_KPL_SF")       var approximate_KPL_SF: Double = 0.0  //  kilometers per liter
    @AppStorage("approximate_MPG_SF")       var approximate_MPG_SF: Double = 0.0
    @AppStorage("distanceToEmpty_SF")       var distanceToEmpty_SF:  Double = 0.0
    @AppStorage("gallonsRemaining_SF")      var gallonsRemaining_SF:  Double = 0.0
    
    @AppStorage("accumulatedFuelEconomy_SF")  var accumulatedFuelEconomy_SF: Double = 0.0
    @AppStorage("fuelEconomyCount_SF")        var fuelEconomyCount_SF: Int = 0
    @AppStorage("fuelEconomy_SF")             var fuelEconomy_SF:  Double = 0.0
 
    
    
    var cancellables = Set<AnyCancellable>()
    public let obdService: OBDService   //sr AI
    


        //#################################  Setup data variables outside of View
    
        //  Some conversion formulas
        //       Convert liters to gallons: \(\text{Gallons per Hour (GPH)} = \text{L/h} \div 3.7854\)
        //       Find GPH: Multiply your \(\text{L/h}\) rate by \(0.264172\) to convert it to Gallons per Hour (GPH).
        //       Find MPH: Ensure your speed is converted to Miles per Hour (\(\text{km/h} \times 0.621371\)).
    
    
        //   approximate Miles per Hour

    public var vehicleSpeed: Double {
        let speed1 = (try? speedResponse.get())  // speed seems to be MPH
        let speed = Double(speed1?.measurementResult?.value ?? 1.0)       //  vehicleSpeed =   // Adjusted minimum for Kilometers or Miles
        let speedInKPH = Measurement(value: speed, unit: UnitSpeed.kilometersPerHour)
        return useMetric ?  speedInKPH.value : speedInKPH.converted(to: .milesPerHour).value
    }
 
    
        //   approximate Liters per Kilometer
    public var approximateLPK: Double {
        let fuelRate = (try? fuelRateResponse.get())
     //   let speed = (try? speedResponse.get())
        let speed = vehicleSpeed
        return (fuelRate?.measurementResult?.value ?? 1.4) * speed
    }
    
        //   approximate Gallons per Hour
    public var approximateGPH: Double {
        let fuelRate = (try? fuelRateResponse.get())
        return (fuelRate?.measurementResult?.value ?? 1.0 ) * 0.264172  // convert liters to gallons
    }
    
        //   approximate Liters  per Hour
    public var approximateLPH: Double {
        let fuelRate = (try? fuelRateResponse.get())
        return (fuelRate?.measurementResult?.value ?? 1.0 )  // liters per hour
    }
    
    
    
    
    public var approximateMPG: Double {
     //   let speed1 = (try? speedResponse.get())
     //   let speed = Double((speed1?.measurementResult?.value ?? 1.0))
     //   if !approximateGPH.isFinite || !speed.isFinite { return 0.0 }
        let gph = approximateGPH.isFinite ? approximateGPH : 1
        let speed = vehicleSpeed.isFinite ? vehicleSpeed : 1
        let sf = approximate_MPG_SF.isFinite ? approximate_MPG_SF : 0.0
        obdDebug("In approxMPG: SF:  \(sf)  speed: \(speed)  gph: \(gph)  ")
        let calcApproximateMPG = speed / gph
        if calcApproximateMPG.isFinite {
            if calcApproximateMPG < 8 {
                return sf }
           }
        return calcApproximateMPG.isFinite ? calcApproximateMPG : sf
    }

 
    
        //   approximate Kilometers per Liter
    public var approximateKPL: Double {
        let speed = vehicleSpeed.isFinite ? vehicleSpeed : 1
        let lph = approximateLPH.isFinite ? approximateLPH : 1
        let sf = approximate_KPL_SF.isFinite ? approximate_KPL_SF : 0.0
        let calcApproximateKPL = speed /  lph
        return calcApproximateKPL.isFinite ? calcApproximateKPL : sf

    }
    
    
    public var gallonsRemaining: Double {
        let fuelLevel = (try? fuelLevelResponse.get())
        let sf = gallonsRemaining_SF.isFinite ? gallonsRemaining_SF : 0.0
        obdDebug("In gallonsRemaining:  \(sf)")
        if (fuelLevel?.measurementResult?.value ?? 0.0) > 0 {
            let calcGallonsRemaining = (fuelLevel?.measurementResult?.value ?? 100.0) / 100   * fueltankSize
            return calcGallonsRemaining
           } else {
            return sf
        }
    }
   
    
    public var distanceToEmpty: Double {
        let mpg = approximateMPG.isFinite  ?  approximateMPG   : approximate_MPG_SF
        let gr =  gallonsRemaining.isFinite  ? gallonsRemaining  :  gallonsRemaining_SF
        let sf =  distanceToEmpty_SF.isFinite ? distanceToEmpty_SF : 0.0
        obdDebug("In DTE: SF:  \(sf)  gr: \(gr)  mpg: \(mpg)  ")
        let calcDistanceToEmpty = gr * mpg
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
        let obd2info = try await obdService.startConnection(preferedProtocol: .protocol7)
        //  let obd2info = try await obdService.startConnection()
        print(obd2info)
    }
    
    func stopConnection() {
        obdDebug(" === Trace === In ViewModel func  stopConnection")
        obdService.stopConnection()
    }
    
    func switchConnectionType() {
        obdDebug(" === Trace === In ViewModel func  switchConnectionType")
        obdService.switchConnectionType(.bluetooth)
    }
    
    func getStatus() async {
        obdDebug(" === Trace === In ViewModel func  getStatus")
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
            let response: Result<DecodeResult, DecodeError> = try await obdService.sendCommand(fuelRateCommand)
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
            let response: Result<DecodeResult, DecodeError> = try await obdService.sendCommand(fuelLevelCommand)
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
            let response: Result<DecodeResult, DecodeError> = try await obdService.sendCommand(speedCommand)
            self.speedResponse = response
            
            switch response {
                case .success(let decodeResult):
                    let measurements = decodeResult
                    obdDebug("In fetchOBDDataspeed - fuelRateResponse: \(decodeResult)")
                    obdDebug("In fetchOBDDataspeed - measurements: \(measurements)")
                    obdDebug("In fetchOBDDataspeed: MeasurmentResult: \(String(describing: DecodeResult.self)) )")
                    obdDebug("In fetchOBDDataspeed: measurments.self: \(measurements.self) )")
                    obdDebug("In fetchOBDDataspeed: decodeResult    : \(decodeResult) ")
                    obdDebug("In fetchOBDDataspeed: fuelRateResponse   : \(String(describing: Result<DecodeResult, DecodeError>.success))" )
                    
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
         isPolling = false
            //   viewModel.isPolling = false
    }
   
    
}
    
//
//####################################    Main Page
//

// MARK: - Content View
    struct ContentView: View {
        
        @StateObject private var viewModel = ViewModel()
        
        @AppStorage("fueltankSize")             private var fueltankSize: Double = 0.0
        @AppStorage("accumulatedFuelEconomy")   private var accumulatedFuelEconomy: Double = 0.0
        @AppStorage("fuelEconomyCount")         private var fuelEconomyCount: Int = 0
        @AppStorage("pollingInterval")          private var pollingInterval: Int = 5
        
   //     @AppStorage("approximate_MPG_SF")       private var approximate_MPG_SF: Double = 0.0
  //      @AppStorage("distanceToEmpty_SF")       private var distanceToEmpty_SF:  Double = 0.0
      
        
        @State  private var latestConnectionState: ConnectionState = .disconnected
        @State  private var StopbuttonText  = "Stop Continous Update"
        @State  private var StartbuttonText = "Restart Updating"
        @State          var pollerTask: Task<Void, Never>? = nil

        @State  private var isShowingSettings = false
 
        
        

//#################################  View to Display data
// MARK: - some View
        var body: some View {
            
            
        NavigationStack {
            Form {
            VStack(spacing: 10) {
                Spacer()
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
                   .onChange(of: viewModel.distanceToEmpty) { _, newValue in
                        if newValue  > 0 {
                            viewModel.distanceToEmpty_SF = viewModel.distanceToEmpty  } }
             //   Text("Last Known DTE: \(distanceToEmpty_SF,   specifier: "%3.2f")  ")
                
                
                Text("Miles per Gallon Since Fill:  \(viewModel.fuelEconomy_SF,   specifier: "%3.2f")  ")
                   .onChange(of: viewModel.fuelEconomy_SF ) { _, newValue in
                       if newValue  > 0 {
                           viewModel.approximate_MPG_SF = viewModel.fuelEconomy_SF }    }
             //   Text("Last Known MPG: \(approximate_MPG_SF,   specifier: "%3.2f")  ")
                
                Text("MPG Since Last Reset: \(viewModel.fuelEconomy,   specifier: "%3.2f")  ")
                
                
                let poller = DataPoller(viewModel: viewModel)
                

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

                    
                    // Action Buttons
                
                VStack(alignment: .leading, spacing: 20) {
                }
                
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
                                    viewModel.isPolling = true
                                    await poller.startPolling(interval: UInt64(pollingInterval), isPolling: viewModel.isPolling)
                                }
                            } catch {
                                print("Connection error: \(error)")
                            }
                        }
                    }
                    .buttonStyle(.bordered)
                    
                    
                    
                    Button("Disconnect OBD-II") {
                        pollerTask?.cancel()
                        viewModel.stopPolling()
                        viewModel.stopConnection()
                        
                    }
                    
                    
                    .buttonStyle(.bordered)
                    .font(.headline)
                    .foregroundColor(viewModel.isActive ? .green : .secondary)
                    
                        //           Text("The system is \(isActive ? "RUNNING" : "STOPPED")")
                    Button(action: {
                        if viewModel.isActive {
                            pollerTask?.cancel()
                            viewModel.stopPolling()
                            viewModel.stopContinuousUpdates()
                            viewModel.isActive = false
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
                    
                    
                        // Display Settings menu
                    Button(action: { isShowingSettings = true })
                    { Label("Settings", systemImage: "gearshape")  }
                        // Modifier that catches the state change and presents the view
                        .fullScreenCover(isPresented: $isShowingSettings)
                    {  SettingsView()
                    }
                    .padding(10)
                    .buttonStyle(.bordered)
                    .bold()
                    .cornerRadius(10)
                    .font(.headline)
                        // .foregroundColor(isActive ? .blue : .secondary)
                    
                }
                Text("All calculated fields are approximations")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
                //        .padding()
            .frame(maxWidth: .infinity)
            .multilineTextAlignment(.center)
        }
    }
   }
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
            var normalizedFuelEconomy: Double {
                if viewModel.approximateMPG.isFinite && viewModel.approximateMPG > 0 {
                    viewModel.fuelEconomyCount += 1
                    viewModel.accumulatedFuelEconomy += viewModel.approximateMPG}
                obdDebug("Normalizing Fuel Economy: \(viewModel.approximateMPG) -  count: \(viewModel.fuelEconomyCount)  Accum: \(viewModel.accumulatedFuelEconomy)")
                guard viewModel.fuelEconomyCount > 0 else {
                    return 0.0
                }
                return Double (viewModel.accumulatedFuelEconomy / Double (viewModel.fuelEconomyCount))
            }
            
            var normalizedFuelEconomy_SF: Double {
                if viewModel.approximateMPG.isFinite && viewModel.approximateMPG > 0 {
                      viewModel.fuelEconomyCount_SF += 1
                      viewModel.accumulatedFuelEconomy_SF += viewModel.approximateMPG}
                obdDebug("Normalizing Fuel Economy SF: \(viewModel.approximateMPG) -  count: \(viewModel.fuelEconomyCount_SF)  Accum: \(viewModel.accumulatedFuelEconomy_SF)")
                guard viewModel.fuelEconomyCount_SF > 0 else {
                    return 0.0
                }
                return Double (viewModel.accumulatedFuelEconomy_SF / Double (viewModel.fuelEconomyCount_SF))
            }
            
            
            
        //           let speed = await viewModel.fetchOBDDataSpeed()
        //            let fuelLevel = await viewModel.fetchOBDDatafuelLevel()
            
        // Thread-safe update back to Main actor view model
    //TODO: fix when not real fuel level returned it clears counters (may be fixed needs more testing)
            await MainActor.run {
                viewModel.fuelEconomy = normalizedFuelEconomy
                viewModel.fuelEconomy_SF = normalizedFuelEconomy_SF
                viewModel.fuelRateResponse =  fuelRate1
                viewModel.speedResponse = speed1
                viewModel.fuelLevelResponse = fuelLevel1
                
                let fuelLevelx = (try? viewModel.fuelLevelResponse.get())
                let calcGallonsRemaining = (fuelLevelx?.measurementResult?.value ?? 0.0) / 100 * viewModel.fueltankSize
                obdDebug("FuelLevelCalc: \(calcGallonsRemaining) -  Stored fuelLevel: \(viewModel.gallonsRemaining_SF)")
                
                
                if  calcGallonsRemaining  >  viewModel.gallonsRemaining_SF {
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
//####################################    Settings Page
//
    struct SettingsView: View {
        @Environment(\.dismiss) private var dismiss
        
            // AppStorage bindings
        @AppStorage("useMetric")                private var useMetric = false
        @AppStorage("pollingInterval")          private var pollingInterval = 5
        @AppStorage("fueltankSize")             private var fueltankSize = 40.0
      
        @AppStorage("accumulatedFuelEconomy")   private var accumulatedFuelEconomy: Double = 0.0
        @AppStorage("fuelEconomyCount")         private var fuelEconomyCount = 0
        @AppStorage("approximate_KPL_SF")       private var approximate_KPL_SF: Double = 0.0
        @AppStorage("approximate_MPG_SF")       private var approximate_MPG_SF: Double = 0.0
        @AppStorage("distanceToEmpty_SF")       private var distanceToEmpty_SF:  Double = 0.0
        @AppStorage("gallonsRemaining_SF")      private var gallonsRemaining_SF:  Double = 0.0
        
        @AppStorage("accumulatedFuelEconomy_SF")  private var accumulatedFuelEconomy_SF: Double = 0.0
        @AppStorage("fuelEconomyCount_SF")        private var fuelEconomyCount_SF: Int = 0
        @AppStorage("fuelEconomy_SF")             private var fuelEconomy_SF:  Double = 0.0
        
            // UI State
        @FocusState private var isFieldFocused: Bool
        @State      private var inputString: String = ""
        @State      private var clearFECounters: Bool = false
        @State      private var clearSFCounters: Bool = false
        
        
            // Clamping Boundaries
        private var fuelminLevel: Double {
            useMetric ? 37.85 : 10.0 // Adjusted minimum for Liters vs Gallons
        }
        
        private var fuelmaxLevel: Double {
            useMetric ? 189.27 : 50.0
        }
        
        var body: some View {
            NavigationStack { // Provides proper top/bottom spacing for Forms
                Form {
                    Section(header: Text("Units & Performance")) {
                        Toggle("Use Metric Units (Liters)", isOn: $useMetric)
                            .toggleStyle(.switch)
                        
                        Picker("Polling Interval", selection: $pollingInterval) {
                            ForEach([5, 7, 11, 15, 25, 60], id: \.self) { number in
                                Text("\(number)s").tag(number)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                    
                    Section(header: Text("Fuel Configuration")) {
                        HStack {
                            Text("Fuel Tank Size:")
                            Spacer()
                            TextField("Size", text: $inputString)
                                .keyboardType(.decimalPad)
                                .scrollDismissesKeyboard(.interactively)
                                .focused($isFieldFocused)
                                .multilineTextAlignment(.trailing)
                                .textFieldStyle(.roundedBorder)
                                .onChange(of: isFieldFocused) { _, isFocused in
                                    if !isFocused {
                                        commitAndClampValue()
                                    }
                                }
                        }
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Toggle("Clear Fuel Economy Counters", isOn: $clearFECounters)
                                .toggleStyle(.switch)
                            
                            Text("AFE: \(accumulatedFuelEconomy, specifier: "%.2f") | Count: \(fuelEconomyCount)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .onChange(of: clearFECounters) { _, isToClear in
                                    if isToClear {
                                        accumulatedFuelEconomy = 0.0
                                        fuelEconomyCount = 0
                                        clearFECounters = false
                                    }
                                }
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Toggle("Clear Accumulators Since Tank Fill", isOn: $clearSFCounters)
                            .tint(clearSFCounters  ? .green : .gray)
                            Text("AFE: \(accumulatedFuelEconomy_SF, specifier: "%.2f") | Count: \(fuelEconomyCount_SF)")
                              .font(.caption)
                              .foregroundStyle(.secondary)
                            Text("FE: \(fuelEconomy_SF, specifier: "%.2f") | Remain: \(gallonsRemaining_SF)")
                              .font(.caption)
                              .foregroundStyle(.secondary)
                            Text("DTE: \(distanceToEmpty_SF, specifier: "%.2f") | ~MPG: \(approximate_MPG_SF)  | ~KPL: \(approximate_KPL_SF)")
                              .font(.caption)
                              .foregroundStyle(.secondary)
                            .onChange(of: clearSFCounters) { _, isToClear in
                                if isToClear {
                                    accumulatedFuelEconomy_SF = 0.0
                                    fuelEconomyCount_SF = 0
                                    fuelEconomy_SF = 0.0
                                    gallonsRemaining_SF = 0.0
                                    distanceToEmpty_SF = 0.0
                                    approximate_MPG_SF = 0.0
                                    approximate_KPL_SF = 0.0
                                    clearSFCounters = false
                                
                                }
                            }
                    }
                

                    
                    Section {
                        Button(action: { dismiss() }) {
                            Text("Dismiss Page")
                                //   .frame(maxWidth: .width)
                                //  .alignmentGuide(.horizontal) { d in d[.center] }
                        }
                        .buttonStyle(.bordered)
                        .tint(.gray)
                        .foregroundStyle(.black)
                     //   .foregroundColor(.black)
                    }
                }
                .navigationTitle("Settings")
            }
            .onAppear {
                formatDoubleToString(fueltankSize)
            }
        }
        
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
        }
        
        private func formatDoubleToString(_ value: Double) {
            if value.truncatingRemainder(dividingBy: 1) == 0 {
                inputString = String(format: "%.0f", value)
            } else {
                inputString = String(format: "%.1f", value)
            }
        }
    }
        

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
