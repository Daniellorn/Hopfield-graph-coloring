package main

import "core:fmt"
import rl "vendor:raylib"
import "core:math"
import "core:math/rand"
import "core:strings"

N :: 8
K :: 4
c1 :: 1
c2 :: 1
RADIUS :: 40.0
HOPFIELD_NEURONS :: N * K
COLORS := [4]rl.Color{rl.RED, rl.GREEN, rl.BLUE, rl.YELLOW}

Neuron :: struct 
{
    colour : rl.Color
}

HopfieldNeuron :: struct
{
    spin : i32,
    h : f32
}

Graph :: struct
{
    nodes : [N]Neuron,
    adjMatrix : [N * N]i32
}

HopfieldGraph :: struct
{
    neurons : [N * K]HopfieldNeuron,
    weights : [N*K * N*K]f32
}

AddEdge :: proc(g : ^Graph, u, v : int)
{
    g.adjMatrix[u * N + v] = 1
    g.adjMatrix[v * N + u] = 1
}

InitGraph :: proc(g : ^Graph)
{
    AddEdge(g, 0, 1)
    AddEdge(g, 0, 2)
    AddEdge(g, 0, 3)
    AddEdge(g, 0, 6)
    AddEdge(g, 0, 7)
    AddEdge(g, 1, 3)
    AddEdge(g, 1, 5)
    AddEdge(g, 1, 7)
    //AddEdge(g, 1, 2)
    AddEdge(g, 2, 3)
    AddEdge(g, 2, 4)
    AddEdge(g, 2, 6)
    AddEdge(g, 3, 4)
    AddEdge(g, 3, 5)

    for i in 0..<len(g.nodes)
    {
        g.nodes[i].colour = rl.BLACK
    }
}

InitHopfieldGraph :: proc(hg: ^HopfieldGraph, g : ^Graph)
{
    for i in 0..<N
    {
        for j in 0..<K
        {
            idx := i * K + j
            hg.neurons[idx].spin = i32(rand.int_range(0, 2))
            hg.neurons[idx].h = c2
        }
    }

    for i in 0..<len(hg.weights)
    {
        hg.weights[i] = 0.0
    }

    for i in 0..<N
    {
        for j in 0..<N
        {
            for a in 0..<K
            {
                for b in 0..<K
                {
                    idx_A := i * K + a
                    idx_B := j * K + b
                    weight : f32 = 0.0
    
                    if i != j && g.adjMatrix[i * N + j] == 1 && a == b
                    {
                        weight += -2* f32(c1)
                    }
    
                    if i == j && a != b
                    {
                        weight += -2 * f32(c2)
                    }
    
                    if idx_A == idx_B
                    {
                        weight = 0.0
                    }
    
                    hg.weights[idx_A * HOPFIELD_NEURONS + idx_B] = weight
                }
            }
        }
    }
}

GlauberDynamic :: proc(hg: ^HopfieldGraph)
{
    i := rand.int_range(0, HOPFIELD_NEURONS)
    randNeuron := &hg.neurons[i]

    s := randNeuron.h
    for j in 0..<HOPFIELD_NEURONS
    {
        s += hg.weights[i * HOPFIELD_NEURONS + j] * f32(hg.neurons[j].spin)
    }

    randNeuron.spin = math.clamp(i32(math.sign(s)), 0, 1)
}

ApplyHopfield :: proc(hg: ^HopfieldGraph, g: ^Graph)
{
    for i in 0..<N
    {
        for k in 0..<K
        {
            idx := i * K + k
            if hg.neurons[idx].spin == 1
            {
                c := COLORS[k]
                g.nodes[i].colour = c
                break
            }
        }
    }
}

main :: proc()
{
    g: Graph
    InitGraph(&g)

    hg: HopfieldGraph
    InitHopfieldGraph(&hg, &g)

    rl.InitWindow(1280, 720, "Hopfield")
    defer rl.CloseWindow()
    
    rl.SetTargetFPS(60)

    positions : [N]rl.Vector2
    positions[0] = rl.Vector2{1280 / 2.0, 720 / 2.0 - 200}
    positions[1] = rl.Vector2{1280 / 2.0 - 200, 720 / 2.0}
    positions[2] = rl.Vector2{1280 / 2.0 + 200, 720 / 2.0}
    positions[3] = rl.Vector2{1280 / 2.0, 720 / 2.0 + 200}
    positions[4] = rl.Vector2{1280 / 2.0 + 200, 720 / 2.0 + 200}
    positions[5] = rl.Vector2{1280 / 2.0 - 200, 720 / 2.0 + 200}
    positions[6] = rl.Vector2{1280 / 2.0 + 200, 720 / 2.0 - 200}
    positions[7] = rl.Vector2{1280 / 2.0 - 200, 720 / 2.0 - 200}

    positions2 : [N]rl.Vector2
    positions2[0] = rl.Vector2{1280 / 2.0 - 500, 720 / 2.0 - 150}
    positions2[1] = rl.Vector2{1280 / 2.0 - 500, 720 / 2.0 - 50}
    positions2[2] = rl.Vector2{1280 / 2.0 - 500, 720 / 2.0 + 50}
    positions2[3] = rl.Vector2{1280 / 2.0 - 500, 720 / 2.0 + 150}

    hopfieldSTART := false

    line := "Press space to start"
    iterations := 0

    for !rl.WindowShouldClose()
    {
        if rl.IsKeyPressed(rl.KeyboardKey.SPACE)
        {
            hopfieldSTART = true
        }

        if hopfieldSTART && iterations < 100
        {
            GlauberDynamic(&hg)
            ApplyHopfield(&hg, &g)
            iterations+=1
            fmt.println("100 ITERACJI: %d ", iterations)
        }

        rl.BeginDrawing()
        rl.ClearBackground(rl.RAYWHITE)


        for i := 0; i < 4; i+=1
        {
            rl.DrawCircleV(positions2[i], RADIUS, COLORS[i])
        }


        for i in 0..<N
        {
            for j in (i + 1)..<N
            {
                if g.adjMatrix[i * N + j] == 1
                {
                    rl.DrawLineV(positions[i], positions[j], rl.BLACK)
                }
            }
        }

        for i := 0; i < N; i+=1
        {
            if !hopfieldSTART
            {
                rl.DrawCircleV(positions[i], RADIUS, rl.RED)
            }
            else
            {
                color := g.nodes[i].colour

                rl.DrawCircleV(positions[i], RADIUS, color)
            }
        }

        if hopfieldSTART
        {
            line = ""
        }

        rl.DrawText(strings.clone_to_cstring(line), 20, 20, 24, rl.DARKGRAY)

        rl.EndDrawing()
    }

    

}
