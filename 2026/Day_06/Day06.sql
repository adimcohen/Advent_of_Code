declare @Input varchar(max) =
'7-8
6-9,8
1-4,6
5-7,6,2
9-2,4
3-1
8-3'

drop table if exists #Input
drop table if exists AOC_2026_Day05_Map
drop table if exists AOC_2026_Day05_Edges
drop table if exists #Corners
drop table if exists #Distances
drop table if exists #Distances1
drop table if exists #Sides

create table AOC_2026_Day05_Map
	(Light int
	) as node
create table AOC_2026_Day05_Edges as edge
create unique clustered index IX_AOC_2026_Day05_Map on AOC_2026_Day05_Map(Light)
create unique clustered index IX_AOC_2026_Day05_Edges on AOC_2026_Day05_Edges($from_id, $to_id)



;with i as
	(select Light Light1, c.[value] Light2
		from string_split(replace(@Input, char(10), ''), char(13), 1) l
			cross apply (select charindex('-', l.[value], 1) ind) i
			cross apply (select left(l.[value], ind - 1) Light
							, substring(l.[value], ind + 1, len(l.[value])) connections
						) p
			cross apply string_split(connections, ',') c
	)
select Light1, Light2
into #Input
from i
union
select Light2, Light1
from i

select Light1 Light
into #Corners
from #Input
group by Light1
having count(*) = 2

insert into AOC_2026_Day05_Map
select distinct Light1
from #Input

insert into AOC_2026_Day05_Edges
select a.$node_id, b.$node_id
from AOC_2026_Day05_Map a
	inner join #Input on Light1 = a.Light
	inner join AOC_2026_Day05_Map b on b.Light = Light2

select i.Light StartLight
	, last_value(i1.Light) within group (graph path) LastLight,
	string_agg(cast(i1.Light as varchar(max)), ',') within group (graph path) Rt,
	len(string_agg(cast(isnull(nullif(i1.Light, i1.Light), '1') as varchar(max)), '') within group (graph path)) Steps
into #Distances
from AOC_2026_Day05_Map i,
	AOC_2026_Day05_Edges for path e,
	AOC_2026_Day05_Map for path i1
where match(shortest_path(i(-(e)->i1)+))
	and i.Light in (select c.Light
						from #Corners c
					)

select LastLight Answer1
from #Distances
group by LastLight, Steps
having count(*) = 4

--part 2 only works with the real input (maybe only my real input :))
drop table if exists #Coordinates

create table #Coordinates(p int,
							y int,
							x int
							)
insert into #Coordinates
values(1, 47, 30)
	, (2, 29, 59)
	, (3, 56, 35)

;with i as
	(select i.Light StartLight
			, last_value(i1.Light) within group (graph path) LastLight,
			string_agg(cast(i1.Light as varchar(max)), ',') within group (graph path) Rt,
			len(string_agg(cast(isnull(nullif(i1.Light, i1.Light), '1') as varchar(max)), '') within group (graph path)) Steps
		from AOC_2026_Day05_Map i,
			AOC_2026_Day05_Edges for path e,
			AOC_2026_Day05_Map for path i1
		where match(shortest_path(i(-(e)->i1)+))
			and i.Light in (1, 2, 3, 2026)
	)
select *
into #Distances1
from i
where LastLight != StartLight

;with i as
	(select top 1 i1.StartLight, i1.LastLight, left(i1.Rt, charindex(',', i1.Rt, 1)) FirstStep
		from #Distances i2026
			inner join #Distances i1 on i1.StartLight = i2026.StartLight
								and left(i1.Rt, charindex(',', i1.Rt, 1)) = left(i2026.Rt, charindex(',', i2026.Rt, 1))
		where i2026.LastLight = 2026
			and i1.LastLight in (1, 2, 3)
		order by i1.Steps
	)
	, i1 as
	(select *
		from #Distances
		where LastLight in (select Light
							from #Corners
							)
			and LastLight != StartLight
			and Steps = (select sqrt(count(*))
							from AOC_2026_Day05_Map
						) - 1
	)
	, i2 as
	(select i1.StartLight, i1.Rt
		from i
			inner join i1 on i1.StartLight = i.StartLight
						and i1.Rt like i.FirstStep + '%'
	)
	, Sides as
	(select StartLight, ordinal, cast([value] as int) Side
		from i2
			cross apply string_split(Rt, ',', 1)
	)
	, i3 as
	(select s.StartLight, d.StartLight CoordinateLight, s.Side, s.ordinal, d.Steps, row_number() over(partition by d.StartLight order by d.Steps) rn
		from Sides s
			inner join #Distances1 d on LastLight = Side
		where d.StartLight in (1, 2, 3)
	)
	, i4 as
	(select top 1 *
		from i3
		where rn = 1
		order by Steps
	)
select concat(y2026, ',', x2026) Answer2
from i4
	cross apply (select case CoordinateLight
							when 1 then 'Left'
							when 3 then 'Buttom'
							when 2 then 'Unknown'
						end Wall
				) w
	inner join #Coordinates on p = i4.CoordinateLight
	cross apply (select y + case Wall
							when 'Top' then -1
							when 'Bottom' then 1
							else 0
						end * i4.Steps SideY
					, x + case Wall
								when 'Left' then -1
								when 'Right' then 1
								else 0
							end * i4.Steps SideX
				) sco
	cross apply (select top 1 s.ordinal, d.Steps
					from Sides s
						inner join #Distances1 d on d.StartLight = 2026
													and d.LastLight = s.Side
					order by d.Steps
				) ds
	cross apply (select sco.SideY + case Wall
									when 'Left' then -(ds.ordinal - i4.ordinal)
									when 'Right' then -(ds.ordinal - i4.ordinal)
									when 'Top' then ds.Steps
									when 'Buttom' then -ds.Steps
									else 0
								end y2026
					, sco.SideX + case Wall
									when 'Left' then ds.Steps
									when 'Right' then -ds.Steps
									when 'Top' then -(ds.ordinal - i4.ordinal)
									when 'Buttom' then -(ds.ordinal - i4.ordinal)
									else 0
								end x2026
				) co2026
