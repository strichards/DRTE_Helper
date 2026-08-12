//
//  ContentView.swift
//  OBDII_smple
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
    @Published var fuelRateResponse:   Result<DecodeResult, DecodeError> = .failure(.noData)
    @Published var isLoading = false
    @Published var fuelEconomy:        Double = 0.0
    @AppStorage("fueltankSize")            private var fueltankSize = 0.0
    @AppStorage("approximateLK_MPG")       private var approximateLK_MPG: Double = 0.0
    @AppStorage("distanceToEmptyLK")       private var distanceToEmptyLK: Double = 0.0
    @AppStorage("accumulatedFuelEconomy")  private var accumulatedFuelEconomy: Double = 0.0
    @AppStorage("fuelEconomyCount")        private var fuelEconomyCount: Int = 0
    
    var cancellables = Set<AnyCancellable>()
    public let obdService: OBDService   //sr AI
 

    
    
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

        //#################################  Setup data variables outside of View
                
            //  Some conversion formulas
            //       Convert liters to gallons: \(\text{Gallons per Hour (GPH)} = \text{L/h} \div 3.7854\)
            //       Find GPH: Multiply your \(\text{L/h}\) rate by \(0.264172\) to convert it to Gallons per Hour (GPH).
            //       Find MPH: Ensure your speed is converted to Miles per Hour (\(\text{km/h} \times 0.621371\)).

                
            //   approximate Liters per Kilometer
              public var approximateLPK: Double {
                    let fuelRate = (try? fuelRateResponse.get())
                    let speed = (try? speedResponse.get())
                        return (fuelRate?.measurementResult?.value ?? 1.4) * (speed?.measurementResult?.value ?? 1.0)
                }
                
            //   approximate Gallons per Hour
              public var approximateGPH: Double {
                    let fuelRate = (try? fuelRateResponse.get())
                        return (fuelRate?.measurementResult?.value ?? 0.0) * 0.264172
                }

                
            //   approximate Miles per Gallon
              public var approximateMPG: Double {
                    let  speed = (try? speedResponse.get())  // speed assume KPH
                         return (((speed?.measurementResult?.value ?? 35.0) * 0.621371) /  approximateGPH)
                }
                
//            //   Normalized fuelEconomy in MPG (later convert to LitersPerKilometer by dividing the fuel economy value by 2.352)
//                var normalizedFuelEconomy: Double {
//                    fuelEconomyCount += 1
//                    accumulatedFuelEconomy += approximateMPG
//                    obdDebug("Normalizing Fuel Economy: \(approximateMPG) -  count: \(fuelEconomyCount)")
//                    guard fuelEconomyCount > 0 else {
//                          return 0.0
//                      }
//                    return Double (accumulatedFuelEconomy / Double (fuelEconomyCount))
//                }
                
                    
               public var gallonsRemaining: Double {
                    // Safe unwrap fallback
                    let fuelLevel = (try? fuelLevelResponse.get())
                        return (fuelLevel?.measurementResult?.value ?? 1.0) / 100   * fueltankSize
                }
                
                
               public var distanceToEmpty: Double {
                  //  return (0.0)
                    return(gallonsRemaining * approximateMPG)
                }

    
    
    init(obdService: OBDService = OBDService(connectionType: .bluetooth)) {
        self.obdService = obdService
 

        obdService.$connectionState
                    .receive(on: DispatchQueue.main)
                    .assign(to: \.connectionState, on: self)
                    .store(in: &cancellables)
    }

  // MARK: - startContinousUpdates
    func startContinousUpdates() {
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
        obdService.addPID(command)
      //  obdInfo("AddPID ContentView command  - command: \(command)", category: .service)
        obdInfo("""
                obdDebug("addPID ContentView command  - command: \(command)
                """)
    }

    func stopContinuousUpdates() {
        cancellables.removeAll()
    }

    func startConnection() async throws  {
        let obd2info = try await obdService.startConnection(preferedProtocol: .protocol7)
      //  let obd2info = try await obdService.startConnection()
        print(obd2info)
    }

    func stopConnection() {
        obdService.stopConnection()
    }

    func switchConnectionType() {
        obdService.switchConnectionType(.bluetooth)
    }

    func getStatus() async {
        let status = try? await obdService.getStatus()
        print(status ?? "nil")
    }

    func getTroubleCodes() async {
        let troubleCodes = try? await obdService.scanForTroubleCodes()
        print(troubleCodes ?? "nil")
    }
 
    
  // MARK: - fetchOBDDatafuelRate
    func fetchOBDDatafuelRate() async ->Result<DecodeResult, DecodeError>  {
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

 
}
@Observable
class AppSettings {
    var useMetric: Bool = false
    var username: String = ""
    var fueltankSize: Double = 0.0
}



struct SettingsView: View {
    @Environment(\.dismiss)             var dismiss
    @AppStorage("useMetric")           private var useMetric = false
    @AppStorage("pollingInterval")     private var pollingInterval = 5
    @AppStorage("fueltankSize")        private var fueltankSize = 40.0
    @State                             private var inputString: String = ""
    @FocusState                        private var isFieldFocused: Bool

    
    var fuelminLevel = 10.0
    var fuelmaxLevel = 50.0
    
     
    private var decimalFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter     }
    
    var body: some View {
        
        ZStack {
        
            Form {
                HStack {
                    Toggle("Use Metric Units Rather Than Imperial", isOn: $useMetric)
                        .toggleStyle(.switch)
                }
               
                            
                let numbers = [5, 7, 11, 15, 25, 60]
                HStack {
                  //  Text("Polling Interval: ")
                    Picker("Select a Polling Interval", selection: $pollingInterval) {
                        ForEach(numbers, id: \.self) { number in
                            Text("\(number)").tag(number)
                        }
                    }
                 //   .textFieldStyle(RoundedBorderTextFieldStyle())
                 //   .foregroundStyle(.primary)
                    .foregroundColor(.black)
                    .pickerStyle(.menu)
                    .tint(.black)
                }

                
                HStack {
                    Text("Fuel Tank Size:")
                        // Bind to the local string so typing is never interrupted
                    TextField("Fuel Tank Size", text: $inputString)
                        .keyboardType(.decimalPad)
                        .scrollDismissesKeyboard(.interactively)
                        .focused($isFieldFocused)
                        // Monitor focus changes instead of text changes
                        .onChange(of: isFieldFocused) { oldValue, isFocused in
                            if !isFocused {
                                    // User left the text box
                                commitAndClampValue()
                            }
                        }
                }
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .foregroundStyle(.primary)
                .onAppear {
                        // Initial load of the value into the text field
                    formatDoubleToString(fueltankSize)
                }
                
                VStack(spacing: 20) {
                    Button("Dismiss Page") {
                        dismiss() // Closes the full screen modal
                    }
                    .padding()
                  //  .background(Color.gray)
                    .foregroundColor(.black)
                    .cornerRadius(10)
                    .buttonStyle(.bordered)
                    .tint(.gray)
                }
            }
        }
    }
    
    func commitAndClampValue() {
        // 1. Clean the string to handle localized commas and dots safely
        let sanitized = inputString.replacingOccurrences(of: ",", with: ".")
        
        // 2. Parse the string to a Double
        guard let typedValue = Double(sanitized) else {
            // Fallback if the user typed nonsense or left it blank
            formatDoubleToString(fueltankSize)
            return
        }
        
        
        var fuelmaxLevel: Double {
            useMetric ? 189.27 : 50.0
        }
        
        // 3. Apply your validation and clamping rules
        if typedValue > fuelmaxLevel {
            fueltankSize = fuelmaxLevel
        } else if typedValue < fuelminLevel {
            fueltankSize = fuelminLevel
        } else {
            fueltankSize = typedValue
        }
        
        // 4. Re-format the text field string cleanly (e.g., removes trailing dots)
        formatDoubleToString(fueltankSize)
    }
    
    func formatDoubleToString(_ value: Double) {
        // Formats the Double back to text without trailing zeros if it's a whole number
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            inputString = String(format: "%.0f", value)
        } else {
            inputString = String(value)
        }
    }
}

//struct ModalDetailPage: View {
//    // Environment property wrapper used to close the page
//    @Environment(\.dismiss) var dismiss
//    
//    var body: some View {
//        ZStack {
//         //   Color.green.ignoresSafeArea()
//            
//        VStack(spacing: 20) {
//           //     Text("This covers the entire screen completely!")
//            //        .font(.title)
//            //        .foregroundColor(.white)
//                
//                Button("Dismiss Page") {
//                    dismiss() // Closes the full screen modal
//                }
//                .buttonStyle(.borderedProminent)
//                .tint(.red)
//            }
//        }
//    }
//}



// MARK: - Content View
    struct ContentView: View {
        @StateObject private var viewModel = ViewModel()
        
        @AppStorage("fueltankSize")            private var fueltankSize: Double = 0.0
        @AppStorage("approximateLK_MPG")       private var approximateLK_MPG: Double = 0.0
        @AppStorage("distanceToEmptyLK")       private var distanceToEmptyLK: Double = 0.0
        @AppStorage("accumulatedFuelEconomy")  private var accumulatedFuelEconomy: Double = 0.0
        @AppStorage("fuelEconomyCount")        private var fuelEconomyCount: Int = 0
        @AppStorage("pollingInterval")         private var pollingInterval: Int = 5
        @State  private var StopbuttonText = "Stop Continous Update"
        @State  private var StartbuttonText = "Restart Updating"
        @State  private var pollerTask: Task<Void, Never>? = nil
        @State  private var isActive: Bool = true
        @State  private var isShowingSettings = false
       

         
       



//#################################  View to Display data
 // MARK: - some View
        var body: some View {
            
      
            
            VStack(spacing: 10) {
                Text("Connection State: \(String(describing: viewModel.connectionState))")
                
               let fuelUsage = (try?  viewModel.fuelRateResponse.get())

            // Engine Fuel Rate Section
                if (fuelUsage?.measurementResult?.value ?? 0.0 ) > 0 {
                    let fuelRate = (try?  viewModel.fuelRateResponse.get())
                    Text("Fuel Rate Usage: \(fuelRate?.measurementResult?.value ?? 0.0, specifier: "%2.2f") GPH: \(viewModel.approximateGPH,  specifier: "%2.2f") ")
                        //   Text("            Engine Fuel Rate: \(viewModel.fuelRateResponse ?? 0.0,  specifier: "%2.2f")  L/H ")
                        //   Text("            Engine Fuel Rate: (missing)  L/H ")
                } else {
                    Text("            Engine Fuel Rate:  N/A  ")
                }
               
                
            // Fuel Tank Level Section
                if (fuelUsage?.measurementResult?.value ?? 0.0 ) > 0 {
                        // Example assuming you can extract a Double from the success case
                    let fuelLevel = (try? viewModel.fuelLevelResponse.get())
                    Text("Fuel Tank Level: \(fuelLevel?.measurementResult?.value ?? 0.0, specifier: "%3.2f") %")
                        //  Text("            Fuel Tank Level: \(viewModel.fuelLevelResponse,  specifier: "%2.2f") % ")
                } else {
                    Text("            Fuel Tank Level:  N/A  ")
                }
                
                
            // Vehicle Speed Section
                if (fuelUsage?.measurementResult?.value ?? 0.0 ) > 0 {
                    let vehicleSpeed = (try? viewModel.speedResponse.get())
                    Text("     Vehicle Speed MPH: \((vehicleSpeed?.measurementResult?.value ?? 0.0) * 0.621371, specifier: "%3.2f") ")
                        //    Text("            Vehicle Speed: \(viewModel.speedResponse[.mode1(.speed)]?.value ?? 0.0,  specifier: "%2.2f")  ")
                } else {
                    Text("            Vehicle Speed: N/A  ")
                }
                

                
                
            // Extracted computed math results displayed safely
                Text(" ~ Gallons Remaining: \(viewModel.gallonsRemaining, specifier: "%2.2f")  ")
               
                
                Text(" ~ Distance to Empty: \(viewModel.distanceToEmpty,  specifier: "%3.2f")  ")
                    .onAppear { if viewModel.distanceToEmpty > 0  {
                        distanceToEmptyLK = viewModel.distanceToEmpty }   }
                Text("   Last Known DTE: \(distanceToEmptyLK,   specifier: "%3.2f")  ")
             
                
                Text(" ~ Miles per Gallon:  \(viewModel.approximateMPG,   specifier: "%3.2f")  ")
                    .onAppear { if viewModel.approximateMPG > 0 {
                        approximateLK_MPG = viewModel.approximateMPG }    }
                Text("   Last Known MPG: \(approximateLK_MPG,   specifier: "%3.2f")  ")
 
                Text("   MPG Since Last Reset: \(viewModel.fuelEconomy,   specifier: "%3.2f")  ")
                
                
                let poller = DataPoller(viewModel: viewModel)
                
                
            // Action Buttons
                VStack(spacing: 10) {
                    Button("Connect OBD-II") {
                        Task {
                            do {
                                try await viewModel.stopConnection()
                                try await viewModel.startConnection()
                                    // Pass the view model reference directly to the actor
                                    // let poller = DataPoller(viewModel: viewModel)
                                
                                pollerTask = Task {
                                    await poller.startPolling(interval: 5)
                                }
                            } catch {
                                print("Connection error: \(error)")
                            }
                        }
                    }
                    .buttonStyle(.bordered)
                    
                    
                    
                    Button("Disconnect OBD-II") {
                        pollerTask?.cancel()
                        poller.stopPolling()
                        viewModel.stopConnection()
                        
                    }
                    
                    
                    .buttonStyle(.bordered)
                    .font(.headline)
                    .foregroundColor(isActive ? .green : .secondary)
                    
                        //           Text("The system is \(isActive ? "RUNNING" : "STOPPED")")
                    Button(action: {
                        isActive.toggle()
                        if isActive {
                            pollerTask?.cancel()
                            poller.stopPolling()
                            viewModel.stopContinuousUpdates()
                        } else {
                            pollerTask = Task {
                                await poller.startPolling(interval: UInt64(pollingInterval))
                            }
                        }
                    })  // end Button(action
                  {
                    Text(isActive ? StopbuttonText : StartbuttonText )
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
              }
                    //        .padding()
            }
            
        }




 // MARK: - Data Poller
    actor DataPoller {
        private var isPolling = false
        
        // 4. Fixed: Accept the active View Model into the Actor rather than creating a dead instance
        let viewModel: ViewModel
   //     let contentView: ContentView
  //      var measurements: [OBDCommand: MeasurementResult] = [:]
  //      var fuelRate: Result<DecodeResult, DecodeError> = [:]

        init(viewModel: ViewModel) {
            self.viewModel = viewModel
        }
        

   func startPolling(interval: UInt64) async {
       
       @AppStorage("accumulatedFuelEconomy")  var accumulatedFuelEconomy: Double = 0.0
       @AppStorage("fuelEconomyCount")        var fuelEconomyCount: Int = 0
    
          
       
       isPolling = true
            
            while isPolling {
                // Fetch updates from OBD
                
                
                let fuelLevel1: Result<DecodeResult, DecodeError> =  await viewModel.fetchOBDDatafuelLevel()
                switch fuelLevel1 {
                        case .success(let fuelLevel):
                             obdDebug("In polling fuelLevel:  \(fuelLevel)")
                             obdDebug("In polling fuelLevel:  \(fuelLevel)")
                      
                        case .failure(let error):
                            obdDebug("Error decoding OBD data fuelLevel: \(error)")
                    
                        }
                
                let fuelRate1: Result<DecodeResult, DecodeError> =  await viewModel.fetchOBDDatafuelRate()
                switch fuelRate1 {
                        case .success(let fuelRate):
                             obdDebug("In polling fuelRate:  \(fuelRate)")
                             obdDebug("In polling fuelRate:  \(fuelRate1)")
                      
                        case .failure(let error):
                            obdDebug("Error decoding OBD data fuelRate: \(error)")
                    
                        }
          

                let speed1: Result<DecodeResult, DecodeError> =  await viewModel.fetchOBDDataSpeed()
                switch speed1 {
  //                      case .success(let speed):
                    case .success(let speed):
                             obdDebug("In polling speed:  \(speed)")
                             obdDebug("In polling speed:  \(speed)")
                      
                        case .failure(let error):
                            obdDebug("Error decoding OBD data speed: \(error)")
                    
                        }

                
            //   Normalized fuelEconomy in MPG (later convert to LitersPerKilometer by dividing the fuel economy value by 2.352)
                var normalizedFuelEconomy: Double {
                    fuelEconomyCount += 1
                    accumulatedFuelEconomy += viewModel.approximateMPG
                    obdDebug("Normalizing Fuel Economy: \(viewModel.approximateMPG) -  count: \(fuelEconomyCount)")
                    guard fuelEconomyCount > 0 else {
                          return 0.0
                      }
                    return Double (accumulatedFuelEconomy / Double (fuelEconomyCount))
                }
                    

                
     //           let speed = await viewModel.fetchOBDDataSpeed()
    //            let fuelLevel = await viewModel.fetchOBDDatafuelLevel()
                
                // Thread-safe update back to Main actor view model
                await MainActor.run {
                    viewModel.fuelEconomy = normalizedFuelEconomy
                    viewModel.fuelRateResponse =  fuelRate1
                    viewModel.speedResponse = speed1
                    viewModel.fuelLevelResponse = fuelLevel1
                }
                
                await fetchUpdates()
                
                do {
                    try await Task.sleep(nanoseconds: interval * 1_000_000_000)
                } catch {
                    break // Task cancelled
                }
            }
        }

        func stopPolling() {
            isPolling = false
        }

        private func fetchUpdates() async {
            obdDebug("Polling server for new data...")
        }
    }
#Preview {
    @Previewable
     @State var settings = AppSettings()
      ContentView()
        .environment(settings)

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
