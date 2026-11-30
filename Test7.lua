if not HasSubTabs then
    local updateQueued = false

    local function getUIScale()
        local scale = 1
        local object = TabContainer

        while object do
            local uiScale = object:FindFirstChildOfClass("UIScale")
            if uiScale then
                scale *= uiScale.Scale
            end
            object = object.Parent
        end

        return scale > 0 and scale or 1
    end

    local function updateFullParagraphHeight()
        if Tab.Destroyed then
            return
        end

        local height = math.ceil(
            FullParagraphContainer.AbsoluteSize.Y / getUIScale()
        )

        TabLeft.Position = UDim2.new(0, 0, 0, height)
        TabLeft.Size = UDim2.new(0.5, -3, 1, -height)

        TabRight.Position = UDim2.new(1, 0, 0, height)
        TabRight.Size = UDim2.new(0.5, -3, 1, -height)
    end

    local function queueLayoutUpdate()
        if updateQueued or Tab.Destroyed then
            return
        end

        updateQueued = true

        task.defer(function()
            updateQueued = false

            if not Tab.Destroyed then
                updateFullParagraphHeight()
            end
        end)
    end

    table.insert(
        Tab.Connections,
        FullParagraphContainer:GetPropertyChangedSignal("AbsoluteSize"):Connect(
            queueLayoutUpdate
        )
    )

    table.insert(
        Tab.Connections,
        TabContainer:GetPropertyChangedSignal("Visible"):Connect(function()
            if TabContainer.Visible then
                queueLayoutUpdate()
            end
        end)
    )

    queueLayoutUpdate()
end
