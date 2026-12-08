declare @Input varchar(max) =
'AAAA
BBCD
BBCC
EEEC'

drop table if exists #Input
drop table if exists #Islands
drop table if exists #Rec
drop table if exists #Groups
drop table if exists #MasterGroups
drop table if exists #Rec1

select c.[value] X, r.ordinal Y, cast(substring(r.[value], c.[value], 1) as char(1)) Val, max(c.[value]) over() MaxX, max(r.ordinal) over() MaxY, row_number() over(order by c.[value], r.ordinal) ID
into #Input
from string_split(replace(@Input, char(10), ''), char(13), 1) r
	cross apply generate_series(cast(1 as int), cast(len(r.[value]) as int), cast(1 as int)) c

;with i as
	(select *
			, iif(lag(Val) over(partition by Y order by X) = Val, 1, 0) IsContX
			, iif(lag(Val) over(partition by X order by Y) = Val, 0, 1) IsFirstY
			, iif(lead(Val) over(partition by X order by Y) = Val, 0, 1) IsLastY
		from #Input
	)
	, i1 as
	(select X, Y, Val, max(FirstX) over(partition by Y order by X) FirstX, IsFirstY, IsLastY
		from i
			cross apply (select iif(IsContX = 0, X, null) FirstX) f
	)
select Val, Y, FirstX, max(X) LastX, min(IsFirstY) IsFirstY, min(IsLastY) IsLastY, row_number() over(order by Y, FirstX) ID
	, string_agg(cast(X as varchar(max)), ',') Xs
into #Islands
from i1
group by Val, Y, FirstX

create unique clustered index IX_#Islands on #Islands(Y, Val, FirstX)

;with rec as
	(select Val, Y, FirstX, LastX, ID gID, ID IslandID, 0 StepID
		from #Islands
		where IsFirstY = 1
		union all
		select r.Val, i.Y, i.FirstX, i.LastX, r.gID, i.ID IslandID, StepID + 1
		from rec r
			inner join #Islands i on i.Val = r.Val
								and i.Y = r.Y + 1
								and (i.FirstX between r.FirstX and r.LastX
									or r.FirstX between i.FirstX and i.LastX
									)
	)
select distinct gID, IslandID
into #Rec
from rec

select r1.gID, min(r2.gID) NewGID
into #MasterGroups
from #Rec r1
	cross apply (select top 1 *
					from #Rec r2
					where r2.gID <= r1.gID
						and r2.IslandID = r1.IslandID
				) r2
group by r1.gID

select distinct m.NewGID gID, r.IslandID
into #rec1
from #MasterGroups m
	inner join #Rec r on r.gID = m.gID

;with i as
	(select gID, i.Val, Y, sum(Area) Area
			, string_agg(Xs, ',') Xs
			, count(*)*2 + min(IsFirstY)*sum(Area) Perimeter
		from #rec1 r
			inner join #Islands i on i.ID = r.IslandID
			cross apply (select LastX - FirstX + 1 Area) a
		group by gID, i.Val, Y
	)
	, i1 as
	(select gID, Val, Y, Area, Perimeter, Xs, lead(Xs) over (partition by gID order by Y) NextXs
		from i
	)
	, i2 as
	(select gID, Val, sum(Area) Area, sum(i1.Perimeter + e.Perimeter) Perimeter
		from i1
			cross apply (select sum(iif(c.[value] + p.[value] is null, 1, 0)) Perimeter
							from string_split(Xs, ',') c
								full outer join string_split(NextXs, ',') p on p.[value] = c.[value]

						) e
		group by gID, Val
	)
select sum(Area*Perimeter) Answer1
from i2
order by 1

;with i as
	(select gID, i.Val, Y
			, string_agg(Xs, ',') Xs
		from #rec1 r
			inner join #Islands i on i.ID = r.IslandID
			cross apply (select LastX - FirstX + 1 Area) a
		group by gID, i.Val, Y
	)
	, i1 as
	(select gID, Val, cast([value] as int) X, Y
		from i
			cross apply string_split(Xs, ',')
	)
	, i2 as
	(select *
			, lag(Y) over(partition by gID, X order by Y) PrevY
			, lead(Y) over(partition by gID, X order by Y) NextY
			, lag(X) over(partition by gID, Y order by X) PrevX
			, lead(X) over(partition by gID, Y order by X) NextX
		from i1
	)
	, i3 as
	(select *
			, iif(isnull(PrevX, -1) < X - 1, 1, 0) IsWest
			, iif(isnull(NextX, 9999) > X + 1, 1, 0) IsEast
			, iif(isnull(PrevY, -1) < Y - 1, 1, 0) IsNorth
			, iif(isnull(NextY, 9999) > Y + 1, 1, 0) IsSouth
		from i2
	)
	, i4 as
	(select *
			, iif(IsWest = 1 and isnull(PrevY, -1) = Y - 1 and lag(IsWest, 1, 0) over(partition by gID, X order by Y) = 1, 0, IsWest) West
			, iif(IsEast = 1 and isnull(PrevY, -1) = Y - 1 and lag(IsEast, 1, 0) over(partition by gID, X order by Y) = 1, 0, IsEast) East
			, iif(IsNorth = 1 and isnull(PrevX, -1) = X - 1 and lag(IsNorth, 1, 0) over(partition by gID, Y order by X) = 1, 0, IsNorth) North
			, iif(IsSouth = 1 and isnull(PrevX, -1) = X - 1 and lag(IsSouth, 1, 0) over(partition by gID, Y order by X) = 1, 0, IsSouth) South
		from i3
	), i5 as
	(select gID, Val
			, sum(West + East + North + South) Perimeter
			, count(*) Area
		from i4
		group by gID, Val
	)
select sum(Perimeter*Area) Answer2
from i5