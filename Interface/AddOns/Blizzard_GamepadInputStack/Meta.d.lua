--- @meta _

--- @alias GamepadInputStack.AxisHandler fun(x: number, y: number)
--- @alias GamepadInputStack.RegisterType "AnyDown"|"AnyUp"

--- @alias GamepadInputStack.InputBinding
--- | GamepadInputStack.InputAxisBinding
--- | GamepadInputStack.InputButtonBinding
--- | GamepadInputStack.InputFunctionBinding
--- | GamepadInputStack.InputSignalBinding

--- @class GamepadInputStack.ButtonHandler
--- @field func? fun(down: boolean)
--- @field triggerOnDown? boolean
--- @field triggerOnUp? boolean

--- @class GamepadInputStack.AxisProperties
--- @field key string
--- @field handler GamepadInputStack.AxisHandler

--- @class GamepadInputStack.ButtonProperties
--- @field key string
--- @field button string
--- @field mouseButton string

--- @class GamepadInputStack.FunctionProperties
--- @field key string
--- @field func fun()
--- @field registerTypes string[]
--- @field overboundCallback fun()?

--- @class GamepadInputStack.SignalProperties
--- @field key string
--- @field button string
--- @field signal string?

--- @class GamepadInputStack.StickHandler
--- @field isCentered boolean
--- @field waitForCentering? boolean
--- @field func? GamepadInputStack.AxisHandler

--- @class GamepadInputStack.StackEntry
--- @field insecureGroup GamepadInputStack.BindingGroupMixin
--- @field set GamepadInputStack.InputBindingSet
--- @field stayOnTop boolean
