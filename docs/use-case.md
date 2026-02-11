Module	Function	Description
Authentication Module	UC01-  Login	This use case describes how a user logs into the e-hailing system using their credentials. After successful authentication, the user is redirected to their respective dashboard based on their role.
Parents Module	UC02- Register Parents Account	This use case allow parents to register for an account and gain access to book transportation for their child.
	UC003- Save Home Address	This use case allow parents to set a home address. Home address will be use as a destination/pick-up point for their child.
	UC004- File a complaint	This use case allows parents to voice any complaints about the system, drivers, or any related aspects of the e-hailing service.
Driver Module	UC005- Register as Driver	This use case allows a driver to register for the the e-hailing system. The driver submits their personal information and required documents. The registration is not immediately approved—an Admin must manually review and approve the application before the driver can operate within the system.
	UC006- Toggle Availability	This use case allows a driver to set their availability status in the system. When toggled ON, the driver becomes available to receive ride requests. When toggled OFF, they will not be matched with any students.
	UC007- Toggle Surveillance	This use case allows the driver to toggle the surveillance features on their device, such as the camera and microphone. When toggled ON, the system begins sending video and audio to the server, allowing Live Feed feature to function. When toggled OFF, surveillance features are disabled.
	UC008- Manage Ride Request	This use case allows a driver to view a list of ride requests (including those scheduled ahead) and accept or reject any of them. Ride details include the pickup location and time along with preffered path.
	UC009- Confirm Payment	This use case allow driver to confirm if a payment is made
Ride Module
	UC010- Book A Ride for Student	This use case allows a parent or a teacher to book a ride for their child.
	UC011- Choose Driver	This use case allows the user to select a driver from a list of available drivers.
	UC012- View Driver Details	This use case allows user to see details about a driver.
	UC013- View Driver List	This use case allows the user to view a list of available drivers based on driver’s availability
	UC014- Pay for Ride	This use case will prompt the amount that need to be paid to the driver. The user should press Confirm button if they have handed the driver the cash.
	UC015- Track Current Ride Location	This use case allows the user to see the current real-time location of a booked ride.
	UC016- Monitor Live Feed	This use case allows user to see video and audio feed from the driver of a booked ride.
	UC017- View Ride Details 	This use case allows users to see the details of any past ride
	UC018- View Ride List	This use case allow the users to see all ride previously booked.
Management Module
	UC019- Manage Ride	This use case allows the Admin to view, search, filter and sort all ride details for all users in a tabular format. Additionally, transcribed audio will also be available for the admin to see.
	UC020- Manage Live Feed	This use case allows the admin to view all live feed, including past and current live feed.  
	UC021- Track all rides path and location	This use case allows the admin to view all ride live location, and full path of previous ride in a map interface.
	UC022- Manage Driver	This use case allows the admin to review and approve new driver registrations, suspend approved drivers, or reactivate previously suspended drivers.
	UC023- Manage Guardian Account	This use case allows the Admin to manage guardian (Parent/Teacher) accounts. The Admin can suspend active guardian accounts or reactivate suspended ones.
	UC024- Manage complaints	This use case allows the admin to search,filter,sort and change status of a complaint
	UC025- Adjust Ride Price	This use case allows the admin to adjust the global price of ride. The price will only be affected on future transaction.
