// SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

error NotAllowed();

contract EventTicketing {
    uint256 private eventCounter;

    struct Event {
        uint256 ID;
        string title;
        string location;
        uint256 date;
        uint256 price;
        uint256 quantity;
        uint256 sold;
        address owner;
        bool exists;
    }

    uint256[] public eventIds;
    mapping(uint256 => Event) public events;

    // eventsId -> user -> tickets owned
    mapping(uint256 => mapping(address => uint256)) public ticketsOwned;

    event EventCreated(uint256 indexed eventId, string title);
    event TicketPurchased(uint256 indexed eventId, address indexed buyer, uint256 quantity);
    event FundsWithdrawn(uint256 indexed eventId, uint256 amount);

    function createEvent(
        string memory _title,
        string memory _location,
        uint256 _ticketPrice,
        uint256 _quantity,
        uint256 _date,
        uint256 _sold
    ) public {
        require(_date > block.timestamp, "Date must be in the future");
        require(bytes(_title).length > 0, "Add Title");
        require(bytes(_location).length > 0, "Add Location");
        require(_ticketPrice > 0, "Add Price");
        require(_quantity > 0, "Add Quantity");

        eventCounter += 1;
        uint256 id = eventCounter;
        events[id] = Event(
            eventCounter,
            _title,
            _location,
            _date,
            _ticketPrice,
            _quantity,
            _sold,
            msg.sender,
            true
        );
        eventIds.push(id);

        emit EventCreated(id, _title);
    }

    function buyTickets(uint256 eventId, uint256 quantity) public payable {
        Event storage currentEvent = events[eventId];

        require(currentEvent.owner != msg.sender, "Not allowed");
        require(currentEvent.exists, "Event not found");
        require(currentEvent.quantity >= quantity, "Not enough tickets");
        require(quantity > 0, "Add Quantity");
        require(msg.value >= currentEvent.price * quantity, "Not enough ETH");

        currentEvent.quantity -= quantity;
        currentEvent.sold += quantity;
        ticketsOwned[currentEvent.ID][msg.sender] = quantity;
        emit TicketPurchased(eventId, msg.sender, quantity);

        (bool sent, ) = currentEvent.owner.call{value: msg.value}("");
        require(sent, "Failed to send ETH to creator");

        // Refund excess ETH
        uint256 excess = msg.value - currentEvent.price;
        if (excess > 0) {
            (bool refunded, ) = payable(msg.sender).call{value: excess}("");
            require(refunded, "Failed to refund excess ETH");
        }
    }

    function withdrawFunds() public isOwner {}


    modifier isOwner() {
        _;
    }
}