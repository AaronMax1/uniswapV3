// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/access/Ownable.sol";
contract CreateContractFactory is Ownable{
    uint private constant _true =1;
    uint private constant _false =2;
    mapping(address => uint) public isAdmin;
    uint256 public adminCount;

    error Create2Failed();
    error CallFailed();
    error InvalidCaller();
    error InvalidAdmin();
    error ZeroAddress();
    error AlreadyAdmin();
    error NotAdmin();
    error MismatchedValueSent();
    error OwnerAdminRemovalBlocked();
    error NoAdminsLeft();

    event Deployed(address indexed addr);
    event AdminAdded(address indexed account);
    event AdminRemoved(address indexed account);

    constructor() Ownable(msg.sender){
        isAdmin[msg.sender] = _true;
        adminCount = 1;
    }
    modifier onlyAdmin() {
        if (isAdmin[msg.sender]!=_true) revert InvalidAdmin();
        _;
    }
    /// @param salt consist of two parts. The upper 160bits is the optionally the caller address
    ///             and the lower 96bits can be randomly chosen.
    /// @param initCode bytecode to be deployed.
    /// @param data optional calldata called after the contract is deployed.
    /// @param create2ForwardValue value sent to the deployed contract.
    /// @param callForwardValue value sent alone with the call.
    function deploy(
        bytes32 salt,
        bytes memory initCode,
        bytes memory data,
        uint256 create2ForwardValue,
        uint256 callForwardValue
    ) external payable onlyAdmin returns (address deployed) {
        if (msg.value != create2ForwardValue + callForwardValue) {
            revert MismatchedValueSent();
        }
        assembly {
            deployed := create2(create2ForwardValue, add(0x20, initCode), mload(initCode), salt)
        }
        if (deployed == address(0)) {
            revert Create2Failed();
        }
        if (data.length > 0) {
            bool success;
            assembly {
                success := call(gas(), deployed, callForwardValue, add(0x20, data), mload(data), 0, 0)
            }
            if (!success) {
                revert CallFailed();
            }
        }
        emit Deployed(deployed);
    }

    function addAdmin(address account) external onlyOwner {
        if (account == address(0)) revert ZeroAddress();
        if (isAdmin[account]==_true) revert AlreadyAdmin();
        isAdmin[account] = _true;
        unchecked {adminCount++;}
        emit AdminAdded(account);
    }

    function removeAdmin(address account) external onlyOwner {
        if (isAdmin[account]!=_true) revert NotAdmin();
        if (account == owner()) revert OwnerAdminRemovalBlocked();
        if (adminCount <= 1) revert NoAdminsLeft();
        isAdmin[account] = _false;
        unchecked {adminCount--;}
        emit AdminRemoved(account);
    }

    function _transferOwnership(address newOwner) internal override {
        if (newOwner == address(0)) revert ZeroAddress();
        super._transferOwnership(newOwner);
        if (isAdmin[newOwner]!=_true) {
            isAdmin[newOwner] = _true;
            unchecked {adminCount++;}
            emit AdminAdded(newOwner);
        }
    }
}