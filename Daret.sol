// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title Daret
 * @dev A decentralized implementation of Moroccan Daret (Rotating Savings and Credit Association)
 * @author Your Name
 */

contract Daret {
    
    // ==================== STRUCTS ====================
    
    struct Group {
        uint256 id;
        address creator;
        uint256 contributionAmount;
        uint256 memberCount;
        uint256 currentRound;
        uint256 payoutIndex;
        bool isActive;
        bool isCompleted;
        uint256 totalContributed;
        uint256 createdAt;
    }
    
    struct Member {
        address memberAddress;
        uint256 joinedAt;
        bool hasPaidThisRound;
        bool hasReceivedPayout;
        uint256 totalPaid;
    }
    
    // ==================== STATE VARIABLES ====================
    
    uint256 private groupCounter = 0;
    
    mapping(uint256 => Group) public groups;
    mapping(uint256 => Member[]) public groupMembers;
    mapping(uint256 => mapping(address => bool)) public isMember;
    mapping(uint256 => mapping(address => uint256)) public memberIndex;
    mapping(uint256 => uint256[]) public roundPayments; // Track payments per round
    mapping(uint256 => address) public payoutRecipients; // Track who got paid in each round
    
    // ==================== EVENTS ====================
    
    event GroupCreated(
        uint256 indexed groupId,
        address indexed creator,
        uint256 contributionAmount,
        uint256 memberCount,
        uint256 timestamp
    );
    
    event MemberJoined(
        uint256 indexed groupId,
        address indexed member,
        uint256 timestamp
    );
    
    event MemberRemoved(
        uint256 indexed groupId,
        address indexed member,
        uint256 timestamp
    );
    
    event PaymentMade(
        uint256 indexed groupId,
        address indexed member,
        uint256 amount,
        uint256 round,
        uint256 timestamp
    );
    
    event PayoutDistributed(
        uint256 indexed groupId,
        address indexed recipient,
        uint256 amount,
        uint256 round,
        uint256 timestamp
    );
    
    event GroupCancelled(
        uint256 indexed groupId,
        address indexed creator,
        uint256 timestamp
    );
    
    event GroupCompleted(
        uint256 indexed groupId,
        uint256 timestamp
    );
    
    // ==================== CUSTOM ERRORS ====================
    
    error GroupNotFound();
    error GroupNotActive();
    error NotGroupCreator();
    error NotGroupMember();
    error InvalidContributionAmount();
    error InvalidMemberCount();
    error AlreadyJoined();
    error NotJoined();
    error AlreadyPaidThisRound();
    error InsufficientFunds();
    error AlreadyReceivedPayout();
    error GroupNotFull();
    error AllMembersAlreadyReceived();
    error TransferFailed();
    
    // ==================== MODIFIERS ====================
    
    modifier groupExists(uint256 _groupId) {
        if (_groupId >= groupCounter) revert GroupNotFound();
        _;
    }
    
    modifier onlyGroupCreator(uint256 _groupId) {
        if (msg.sender != groups[_groupId].creator) revert NotGroupCreator();
        _;
    }
    
    modifier onlyGroupMember(uint256 _groupId) {
        if (! isMember[_groupId][msg.sender]) revert NotGroupMember();
        _;
    }
    
    modifier groupIsActive(uint256 _groupId) {
        if (! groups[_groupId].isActive) revert GroupNotActive();
        _;
    }
    
    // ==================== MAIN FUNCTIONS ====================
    
    /**
     * @dev Create a new Daret group
     * @param _contributionAmount Amount each member must contribute per round
     * @param _memberCount Total number of members in the group
     */
    function createGroup(
        uint256 _contributionAmount,
        uint256 _memberCount
    ) external returns (uint256) {
        if (_contributionAmount == 0) revert InvalidContributionAmount();
        if (_memberCount < 2) revert InvalidMemberCount();
        
        uint256 groupId = groupCounter;
        groupCounter++;
        
        groups[groupId] = Group({
            id: groupId,
            creator: msg.sender,
            contributionAmount: _contributionAmount,
            memberCount: _memberCount,
            currentRound: 1,
            payoutIndex: 0,
            isActive: true,
            isCompleted: false,
            totalContributed: 0,
            createdAt: block.timestamp
        });
        
        emit GroupCreated(
            groupId,
            msg. sender,
            _contributionAmount,
            _memberCount,
            block.timestamp
        );
        
        return groupId;
    }
    
    /**
     * @dev Join an existing Daret group
     * @param _groupId ID of the group to join
     */
    function joinGroup(uint256 _groupId) 
        external 
        groupExists(_groupId) 
        groupIsActive(_groupId) 
    {
        Group storage group = groups[_groupId];
        
        if (isMember[_groupId][msg.sender]) revert AlreadyJoined();
        if (groupMembers[_groupId]. length >= group.memberCount) revert GroupNotFull();
        
        isMember[_groupId][msg.sender] = true;
        memberIndex[_groupId][msg. sender] = groupMembers[_groupId].length;
        
        groupMembers[_groupId].push(Member({
            memberAddress: msg.sender,
            joinedAt: block.timestamp,
            hasPaidThisRound: false,
            hasReceivedPayout: false,
            totalPaid: 0
        }));
        
        emit MemberJoined(_groupId, msg.sender, block.timestamp);
    }
    
    /**
     * @dev Make a contribution to the group for the current round
     * @param _groupId ID of the group to contribute to
     */
    function makeContribution(uint256 _groupId) 
        external 
        payable 
        groupExists(_groupId) 
        groupIsActive(_groupId) 
        onlyGroupMember(_groupId) 
    {
        Group storage group = groups[_groupId];
        
        if (msg.value != group.contributionAmount) revert InvalidContributionAmount();
        
        uint256 memberIdx = memberIndex[_groupId][msg.sender];
        Member storage member = groupMembers[_groupId][memberIdx];
        
        if (member.hasPaidThisRound) revert AlreadyPaidThisRound();
        
        // Prevent current payout recipient from paying this round
        if (group.currentRound > 1) {
            address currentPayoutRecipient = payoutRecipients[_groupId];
            if (msg.sender == currentPayoutRecipient) revert AlreadyReceivedPayout();
        }
        
        member.hasPaidThisRound = true;
        member.totalPaid += msg.value;
        group.totalContributed += msg.value;
        
        emit PaymentMade(_groupId, msg.sender, msg.value, group.currentRound, block.timestamp);
    }
    
    /**
     * @dev Distribute payout to the next eligible member
     * @param _groupId ID of the group
     */
    function distributePayout(uint256 _groupId) 
        external 
        groupExists(_groupId) 
        groupIsActive(_groupId) 
        onlyGroupCreator(_groupId) 
    {
        Group storage group = groups[_groupId];
        
        // Check if all members have paid this round
        uint256 paidCount = 0;
        for (uint256 i = 0; i < groupMembers[_groupId].length; i++) {
            if (groupMembers[_groupId][i].hasPaidThisRound) {
                paidCount++;
            }
        }
        
        if (paidCount != groupMembers[_groupId]. length) revert InsufficientFunds();
        
        // Find next member who hasn't received payout
        uint256 payoutAmount = group.contributionAmount * groupMembers[_groupId].length;
        
        uint256 recipientIdx = group.payoutIndex;
        if (recipientIdx >= groupMembers[_groupId].length) {
            revert AllMembersAlreadyReceived();
        }
        
        Member storage recipient = groupMembers[_groupId][recipientIdx];
        
        if (recipient.hasReceivedPayout) {
            revert AlreadyReceivedPayout();
        }
        
        recipient.hasReceivedPayout = true;
        payoutRecipients[_groupId] = recipient. memberAddress;
        
        // Reset payment flags for next round
        for (uint256 i = 0; i < groupMembers[_groupId].length; i++) {
            groupMembers[_groupId][i]. hasPaidThisRound = false;
        }
        
        // Transfer funds
        (bool success, ) = recipient.memberAddress.call{value: payoutAmount}("");
        if (!success) revert TransferFailed();
        
        emit PayoutDistributed(
            _groupId,
            recipient.memberAddress,
            payoutAmount,
            group.currentRound,
            block.timestamp
        );
        
        // Update group state
        group.payoutIndex++;
        group.currentRound++;
        
        // Check if group is completed
        if (group.payoutIndex >= group.memberCount) {
            group.isActive = false;
            group.isCompleted = true;
            emit GroupCompleted(_groupId, block.timestamp);
        }
    }
    
    /**
     * @dev Cancel the group and refund all members
     * @param _groupId ID of the group to cancel
     */
    function cancelGroup(uint256 _groupId) 
        external 
        groupExists(_groupId) 
        onlyGroupCreator(_groupId) 
    {
        Group storage group = groups[_groupId];
        group.isActive = false;
        
        // Refund all members proportionally
        uint256 refundAmount = address(this).balance / groupMembers[_groupId].length;
        
        for (uint256 i = 0; i < groupMembers[_groupId].length; i++) {
            address memberAddr = groupMembers[_groupId][i].memberAddress;
            (bool success, ) = memberAddr. call{value: refundAmount}("");
            if (!success) revert TransferFailed();
        }
        
        emit GroupCancelled(_groupId, msg.sender, block.timestamp);
    }
    
    // ==================== GETTER FUNCTIONS ====================
    
    /**
     * @dev Get group details
     * @param _groupId ID of the group
     */
    function getGroupDetails(uint256 _groupId) 
        external 
        view 
        groupExists(_groupId) 
        returns (Group memory) 
    {
        return groups[_groupId];
    }
    
    /**
     * @dev Get all members in a group
     * @param _groupId ID of the group
     */
    function getGroupMembers(uint256 _groupId) 
        external 
        view 
        groupExists(_groupId) 
        returns (Member[] memory) 
    {
        return groupMembers[_groupId];
    }
    
    /**
     * @dev Get member count in a group
     * @param _groupId ID of the group
     */
    function getMemberCount(uint256 _groupId) 
        external 
        view 
        groupExists(_groupId) 
        returns (uint256) 
    {
        return groupMembers[_groupId].length;
    }
    
    /**
     * @dev Check if address is member of a group
     * @param _groupId ID of the group
     * @param _memberAddress Address to check
     */
    function isMemberOfGroup(uint256 _groupId, address _memberAddress) 
        external 
        view 
        groupExists(_groupId) 
        returns (bool) 
    {
        return isMember[_groupId][_memberAddress];
    }
    
    /**
     * @dev Get member details
     * @param _groupId ID of the group
     * @param _memberAddress Address of the member
     */
    function getMemberDetails(uint256 _groupId, address _memberAddress) 
        external 
        view 
        groupExists(_groupId) 
        returns (Member memory) 
    {
        if (!isMember[_groupId][_memberAddress]) revert NotGroupMember();
        uint256 idx = memberIndex[_groupId][_memberAddress];
        return groupMembers[_groupId][idx];
    }
    
    /**
     * @dev Get total groups created
     */
    function getTotalGroups() external view returns (uint256) {
        return groupCounter;
    }
    
    /**
     * @dev Get current contract balance
     */
    function getContractBalance() external view returns (uint256) {
        return address(this).balance;
    }
    
    // ==================== RECEIVE FUNCTION ====================
    
    receive() external payable {}
}